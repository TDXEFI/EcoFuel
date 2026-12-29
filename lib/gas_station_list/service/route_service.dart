import 'dart:async';
import 'dart:convert';

import 'package:ecofuel/gas_station_list/model/geo_distance.dart';
import 'package:ecofuel/gas_station_list/model/route_result.dart';
import 'package:ecofuel/gas_station_list/service/street_router.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:http/http.dart' as http;

/// Trajet en voiture jusqu'à une station.
///
/// Deux moteurs gratuits sont interrogés, l'IGN et OpenStreetMap, et le trajet
/// le plus rapide l'emporte : leurs erreurs sont des détours, jamais des
/// raccourcis. Comparé à Google Maps, l'écart est en général de 1 à 2 minutes.
class RouteService {
  const RouteService({http.Client? client}) : _client = client;

  static const String _ignUrl = 'https://data.geopf.fr/navigation/itineraire';

  static const Duration _grace = Duration(milliseconds: 1500);

  /// N'existe que pour les tests.
  final http.Client? _client;

  Future<RouteResult> fetchRoute({
    required UserCoordinates start,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async {
    final destination = UserCoordinates(
      latitude: destinationLatitude,
      longitude: destinationLongitude,
    );

    final List<RouteResult> answers = await _collect([
      _ask(_ignUri(start, destination), _readIgn),
      _ask(StreetRouter.route(start, destination), _readStreetRouter),
    ], isDetour: (route) => _isDetour(route, start, destination));

    return answers.fold<RouteResult?>(null, _faster) ??
        (throw Exception('Aucun itinéraire disponible'));
  }

  /// Trois fois le vol d'oiseau : sans doute un départ pris sur l'autoroute.
  static bool _isDetour(
    RouteResult route,
    UserCoordinates start,
    UserCoordinates destination,
  ) {
    final double straightInKm =
        GeoDistance.betweenInMeters(
          latitudeA: start.latitude,
          longitudeA: start.longitude,
          latitudeB: destination.latitude,
          longitudeB: destination.longitude,
        ) /
        1000;

    return route.distanceInKm > 3 * straightInKm + 1;
  }

  /// Les réponses arrivées, sans faire attendre la première plus de [_grace].
  /// Un détour suspect, lui, attend toujours l'avis de l'autre moteur.
  static Future<List<RouteResult>> _collect(
    List<Future<RouteResult?>> requests, {
    required bool Function(RouteResult route) isDetour,
  }) async {
    final answers = <RouteResult>[];
    final ready = Completer<void>();
    Timer? grace;

    void finish() {
      if (!ready.isCompleted) {
        ready.complete();
      }
    }

    for (final request in requests) {
      unawaited(
        request.then((route) {
          if (route != null) {
            answers.add(route);

            if (!isDetour(route)) {
              grace ??= Timer(_grace, finish);
            }
          }
        }),
      );
    }

    unawaited(Future.wait(requests).then((_) => finish()));
    await ready.future;
    grace?.cancel();

    return [...answers];
  }

  static RouteResult _faster(RouteResult? best, RouteResult route) =>
      best == null || route.durationInMinutes < best.durationInMinutes
      ? route
      : best;

  /// `null` quand ce moteur ne répond pas : l'autre suffit.
  Future<RouteResult?> _ask(
    Uri uri,
    RouteResult? Function(Object? body) read,
  ) async {
    try {
      final http.Response response = await (_client?.get(uri) ?? http.get(uri))
          .timeout(StreetRouter.timeout);

      return response.statusCode == 200
          ? read(jsonDecode(response.body))
          : null;
    } catch (_) {
      return null;
    }
  }

  /// L'IGN attend la longitude avant la latitude.
  static Uri _ignUri(UserCoordinates start, UserCoordinates destination) =>
      Uri.parse(_ignUrl).replace(
        queryParameters: {
          'resource': 'bdtopo-valhalla',
          'start': '${start.longitude},${start.latitude}',
          'end': '${destination.longitude},${destination.latitude}',
          'profile': 'car',
          'optimization': 'fastest',
          'distanceUnit': 'meter',
          'timeUnit': 'second',
          'getSteps': 'false',
          'geometryFormat': 'polyline',
        },
      );

  static RouteResult? _readIgn(Object? body) => switch (body) {
    {'distance': final num meters, 'duration': final num seconds} =>
      RouteResult(distanceInKm: meters / 1000, durationInMinutes: seconds / 60),
    _ => null,
  };

  static RouteResult? _readStreetRouter(Object? body) => switch (body) {
    {
      'trip': {'summary': {'length': final num km, 'time': final num seconds}},
    } =>
      RouteResult(distanceInKm: km.toDouble(), durationInMinutes: seconds / 60),
    _ => null,
  };
}
