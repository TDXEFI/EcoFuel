import 'dart:convert';

import 'package:ecofuel/gas_station_list/model/route_result.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:http/http.dart' as http;

/// Trajet en voiture jusqu'à une station, calculé par la Géoplateforme (IGN),
/// gratuite et sans clé.
///
/// Le même moteur que la zone atteignable de la liste : une station « à moins
/// de 10 min » garde ainsi la même durée sur sa fiche. Le service public
/// d'OSRM, utilisé avant, annonçait des trajets de 20 à 40 % trop courts.
class RouteService {
  const RouteService({http.Client? client}) : _client = client;

  static const String _url = 'https://data.geopf.fr/navigation/itineraire';

  static const Duration _timeout = Duration(seconds: 8);

  /// N'existe que pour les tests.
  final http.Client? _client;

  Future<RouteResult> fetchRoute({
    required UserCoordinates start,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async {
    // L'IGN attend la longitude avant la latitude.
    final Uri uri = Uri.parse(_url).replace(
      queryParameters: {
        'resource': 'bdtopo-valhalla',
        'start': '${start.longitude},${start.latitude}',
        'end': '$destinationLongitude,$destinationLatitude',
        'profile': 'car',
        'optimization': 'fastest',
        'distanceUnit': 'meter',
        'timeUnit': 'second',
        'getSteps': 'false',
        'geometryFormat': 'polyline',
      },
    );

    final http.Response response = await (_client?.get(uri) ?? http.get(uri))
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Erreur itinéraire : ${response.statusCode}');
    }

    final Object? body = jsonDecode(response.body);

    if (body case {
      'distance': final num meters,
      'duration': final num seconds,
    }) {
      return RouteResult(
        distanceInKm: meters / 1000,
        durationInMinutes: seconds / 60,
      );
    }

    throw const FormatException('Itinéraire sans durée');
  }
}
