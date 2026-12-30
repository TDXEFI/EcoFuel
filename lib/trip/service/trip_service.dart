import 'dart:convert';

import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/trip/model/trip_route.dart';
import 'package:http/http.dart' as http;

/// Le tracé d'un trajet en voiture, demandé à l'IGN : gratuit, sans compte, et
/// limité à la France comme les prix.
class TripService {
  const TripService({http.Client? client}) : _client = client;

  static const String _url = 'https://data.geopf.fr/navigation/itineraire';

  static const Duration _timeout = Duration(seconds: 15);

  final http.Client? _client;

  Future<TripRoute> fetchRoute(
    UserCoordinates start,
    UserCoordinates end,
  ) async {
    final uri = Uri.parse(_url).replace(
      queryParameters: {
        'resource': 'bdtopo-valhalla',
        'start': '${start.longitude},${start.latitude}',
        'end': '${end.longitude},${end.latitude}',
        'profile': 'car',
        'optimization': 'fastest',
        'distanceUnit': 'meter',
        'timeUnit': 'second',
        'getSteps': 'false',
        'geometryFormat': 'geojson',
      },
    );
    final http.Response response = await (_client?.get(uri) ?? http.get(uri))
        .timeout(_timeout);
    final TripRoute? route = response.statusCode == 200
        ? TripRoute.fromIgn(jsonDecode(response.body))
        : null;

    return route ?? (throw Exception('Aucune route entre ces deux lieux'));
  }
}
