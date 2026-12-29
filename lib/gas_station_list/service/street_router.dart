import 'dart:convert';

import 'package:ecofuel/gas_station_list/service/user_locator.dart';

/// Requêtes au moteur Valhalla d'OpenStreetMap, gratuit et sans clé.
///
/// Il sait partir d'une vraie rue. L'IGN accroche un point à la voie la plus
/// proche : au bord d'une autoroute, il fait rouler jusqu'à la sortie suivante.
abstract final class StreetRouter {
  static const String _host = 'valhalla1.openstreetmap.de';

  static const Duration timeout = Duration(seconds: 7);

  static Uri route(UserCoordinates start, UserCoordinates destination) =>
      _uri('/route', {
        'locations': [_onStreet(start), _point(destination)],
        'directions_type': 'none',
      });

  static Uri reachableWithin(UserCoordinates center, int minutes) =>
      _uri('/isochrone', {
        'locations': [_onStreet(center)],
        'contours': [
          {'time': minutes},
        ],
        'polygons': true,
      });

  /// Tous les trajets de [start] vers [destinations] en une requête.
  static Uri distances(
    UserCoordinates start,
    Iterable<UserCoordinates> destinations,
  ) => _uri('/sources_to_targets', {
    'sources': [_onStreet(start)],
    'targets': [for (final destination in destinations) _point(destination)],
  });

  static Uri _uri(String path, Map<String, Object> request) =>
      Uri.https(_host, path, {
        'json': jsonEncode({'costing': 'auto', ...request}),
      });

  static Map<String, Object> _point(UserCoordinates point) => {
    'lat': point.latitude,
    'lon': point.longitude,
  };

  static Map<String, Object> _onStreet(UserCoordinates point) => {
    ..._point(point),
    'search_filter': {'max_road_class': 'trunk', 'exclude_ramp': true},
  };
}
