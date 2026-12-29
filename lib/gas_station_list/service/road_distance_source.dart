import 'dart:convert';
import 'dart:math';

import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/geo_distance.dart';
import 'package:ecofuel/gas_station_list/service/street_router.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Distances par la route jusqu'aux stations.
abstract interface class RoadDistanceSource {
  /// Les mêmes stations ; celles sans réponse gardent le vol d'oiseau.
  Future<List<GasStation>> measure(
    UserCoordinates start,
    List<GasStation> stations,
  );
}

class NoRoadDistances implements RoadDistanceSource {
  const NoRoadDistances();

  @override
  Future<List<GasStation>> measure(
    UserCoordinates start,
    List<GasStation> stations,
  ) async => stations;
}

class OnlineRoadDistances implements RoadDistanceSource {
  /// Une requête trop longue serait refusée.
  static const int _perRequest = 50;

  /// Au-delà, trop de requêtes pour un service gratuit et partagé.
  static const int _maxStations = 150;

  /// La liste se rafraîchit chaque minute : à l'arrêt, rien à redemander.
  static const double _toleranceInMeters = 100;

  UserCoordinates? _start;
  final Map<String, double> _known = {};

  @override
  Future<List<GasStation>> measure(
    UserCoordinates start,
    List<GasStation> stations,
  ) async {
    if (!_isNear(_start, start)) {
      _start = start;
      _known.clear();
    }

    final List<GasStation> missing = stations
        .take(_maxStations)
        .where((station) => !_known.containsKey(station.id))
        .toList();

    await Future.wait([
      for (int i = 0; i < missing.length; i += _perRequest)
        _fetch(start, missing.sublist(i, min(i + _perRequest, missing.length))),
    ]);

    return [
      for (final station in stations)
        station.withRoadDistance(
          _isNear(_start, start) ? _known[station.id] : null,
        ),
    ];
  }

  Future<void> _fetch(UserCoordinates start, List<GasStation> stations) async {
    try {
      final http.Response response = await http
          .get(
            StreetRouter.distances(start, [
              for (final station in stations)
                UserCoordinates(
                  latitude: station.latitude,
                  longitude: station.longitude,
                ),
            ]),
          )
          .timeout(StreetRouter.timeout);

      final Object? body = jsonDecode(response.body);

      if (body case {'sources_to_targets': [final List<dynamic> row]}
          when _isNear(_start, start)) {
        for (final (i, station) in stations.indexed) {
          if (row[i] case {'distance': final num kilometers}) {
            _known[station.id] = kilometers.toDouble();
          }
        }
      }
    } catch (error) {
      debugPrint('Distances par la route indisponibles : $error');
    }
  }

  static bool _isNear(UserCoordinates? a, UserCoordinates b) =>
      a != null &&
      GeoDistance.betweenInMeters(
            latitudeA: a.latitude,
            longitudeA: a.longitude,
            latitudeB: b.latitude,
            longitudeB: b.longitude,
          ) <=
          _toleranceInMeters;
}
