import 'dart:math';

import 'package:ecofuel/trip/model/trip_route.dart';

/// La bande de terrain autour d'une route, dans la langue de l'API des prix :
/// un rectangle par tronçon. Un seul grand contour se recouperait dans les
/// virages, et l'API le refuse.
abstract final class TripCorridor {
  /// Écart à la route accepté pour une station.
  static const double widthInKm = 2;

  /// Marge des rectangles sur la route allégée ; le tri exact vient après.
  static const double _reachInKm = 2.5;

  /// Au-delà, l'adresse de la requête deviendrait trop longue.
  static const int _legsPerRequest = 20;

  static const double _kmPerDegree = 110.57;

  /// Les conditions à demander, une par requête.
  static List<String> conditionsFor(TripRoute route) {
    final List<String> legs = [
      for (int i = 1; i < route.points.length; i++)
        'within(geom,geom\'POLYGON('
            '${_rectangle(route.points[i - 1], route.points[i])})\')',
    ];

    return [
      for (int i = 0; i < legs.length; i += _legsPerRequest)
        legs.sublist(i, min(i + _legsPerRequest, legs.length)).join(' or '),
    ];
  }

  static String _rectangle(TripPoint a, TripPoint b) {
    final double kmPerLongitude = _kmPerDegree * cos(a.latitude * pi / 180);
    final double dx = (b.longitude - a.longitude) * kmPerLongitude;
    final double dy = (b.latitude - a.latitude) * _kmPerDegree;
    final double length = sqrt(dx * dx + dy * dy);
    final double ux = length == 0 ? 1 : dx / length;
    final double uy = length == 0 ? 0 : dy / length;

    String corner(TripPoint from, int ahead, int aside) {
      final double east = (ahead * ux - aside * uy) * _reachInKm;
      final double north = (ahead * uy + aside * ux) * _reachInKm;

      return '${(from.longitude + east / kmPerLongitude).toStringAsFixed(4)} '
          '${(from.latitude + north / _kmPerDegree).toStringAsFixed(4)}';
    }

    final String start = corner(a, -1, -1);

    return '($start,${corner(b, 1, -1)},${corner(b, 1, 1)},'
        '${corner(a, -1, 1)},$start)';
  }
}
