import 'dart:convert';

import 'package:ecofuel/gas_station_list/enum/travel_time.dart';
import 'package:ecofuel/gas_station_list/model/geo_distance.dart';
import 'package:ecofuel/gas_station_list/model/reachable_area.dart';
import 'package:ecofuel/gas_station_list/service/street_router.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:http/http.dart' as http;

/// Ce qu'on peut atteindre en voiture depuis un point, dans un temps donné.
abstract interface class ReachableAreaSource {
  /// `null` quand la zone est inconnue.
  Future<ReachableArea?> around(UserCoordinates center, TravelTime travelTime);
}

/// Aucune zone connue : la recherche retombe sur une distance approchée.
class UnknownReachableArea implements ReachableAreaSource {
  const UnknownReachableArea();

  @override
  Future<ReachableArea?> around(
    UserCoordinates center,
    TravelTime travelTime,
  ) async => null;
}

/// Isochrones d'OpenStreetMap, qui partent d'une vraie rue ; à défaut, celles
/// de la Géoplateforme (IGN). Les temps ne comptent pas les embouteillages.
class OnlineReachableAreaSource implements ReachableAreaSource {
  OnlineReachableAreaSource({http.Client? client}) : _client = client;

  static const String _ignUrl = 'https://data.geopf.fr/navigation/isochrone';

  /// N'existe que pour les tests.
  final http.Client? _client;

  /// La liste se rafraîchit chaque minute : tant que l'utilisateur n'a pas
  /// vraiment bougé, la dernière zone reste bonne.
  static const double _toleranceInMeters = 300;

  ReachableArea? _last;
  TravelTime? _lastTravelTime;

  @override
  Future<ReachableArea?> around(
    UserCoordinates center,
    TravelTime travelTime,
  ) async {
    final ReachableArea? last = _last;

    if (last != null &&
        _lastTravelTime == travelTime &&
        _isNear(last.center, center)) {
      return last;
    }

    final area = ReachableArea(
      center: center,
      outline: await _fetchOutline(center, travelTime.inMinutes),
    );

    _last = area;
    _lastTravelTime = travelTime;

    return area;
  }

  Future<List<UserCoordinates>> _fetchOutline(
    UserCoordinates center,
    int minutes,
  ) async {
    try {
      return await _read(StreetRouter.reachableWithin(center, minutes));
    } catch (_) {
      return _read(_ignUri(center, minutes));
    }
  }

  Future<List<UserCoordinates>> _read(Uri uri) async {
    final http.Response response = await (_client?.get(uri) ?? http.get(uri))
        .timeout(StreetRouter.timeout);

    if (response.statusCode != 200) {
      throw Exception('Erreur isochrone : ${response.statusCode}');
    }

    final Object? body = jsonDecode(response.body);

    return _outlineOf(switch (body) {
      {'features': [{'geometry': final Object geometry}, ...]} => geometry,
      {'geometry': final Object geometry} => geometry,
      _ => null,
    });
  }

  static Uri _ignUri(UserCoordinates center, int minutes) =>
      Uri.parse(_ignUrl).replace(
        queryParameters: {
          'resource': 'bdtopo-valhalla',
          'point': '${center.longitude},${center.latitude}',
          'costType': 'time',
          'costValue': '${minutes * 60}',
          'profile': 'car',
          'direction': 'departure',
          'geometryFormat': 'geojson',
        },
      );

  static bool _isNear(UserCoordinates a, UserCoordinates b) =>
      GeoDistance.betweenInMeters(
        latitudeA: a.latitude,
        longitudeA: a.longitude,
        latitudeB: b.latitude,
        longitudeB: b.longitude,
      ) <=
      _toleranceInMeters;

  /// GeoJSON donne les points en longitude puis latitude.
  static List<UserCoordinates> _outlineOf(Object? geometry) {
    if (geometry is! Map || geometry['type'] != 'Polygon') {
      throw const FormatException('Isochrone sans contour');
    }

    final List<dynamic> ring = (geometry['coordinates'] as List).first as List;

    if (ring.length < 3) {
      throw const FormatException('Contour d\'isochrone incomplet');
    }

    return [
      for (final point in ring)
        UserCoordinates(
          latitude: ((point as List)[1] as num).toDouble(),
          longitude: (point[0] as num).toDouble(),
        ),
    ];
  }
}
