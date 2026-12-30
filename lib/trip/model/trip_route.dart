import 'dart:math';

/// Un point de la route, et les kilomètres parcourus pour l'atteindre.
typedef TripPoint = ({double latitude, double longitude, double km});

/// Une route entre deux lieux, allégée à ses points utiles : une traversée de
/// la France en compte vingt-cinq mille.
class TripRoute {
  const TripRoute({
    required this.points,
    required this.distanceInKm,
    required this.durationInMinutes,
  });

  /// Écart toléré entre la vraie route et la route allégée.
  static const double _toleranceInKm = 0.5;

  static const double _kmPerDegree = 111.32;

  final List<TripPoint> points;
  final double distanceInKm;
  final double durationInMinutes;

  /// `null` si la réponse de l'IGN n'a pas de tracé exploitable.
  static TripRoute? fromIgn(Object? body) {
    if (body
        case {
          'distance': final num meters,
          'duration': final num seconds,
          'geometry': {'coordinates': final List<dynamic> coordinates},
        }
        when coordinates.length > 1) {
      return TripRoute(
        points: _simplify(_measured(coordinates)),
        distanceInKm: meters / 1000,
        durationInMinutes: seconds / 60,
      );
    }

    return null;
  }

  /// Où un lieu se situe par rapport à la route : son écart, et le kilomètre
  /// où l'on passe au plus près.
  ({double offsetInKm, double atKm}) locate(double latitude, double longitude) {
    final TripPoint place = (latitude: latitude, longitude: longitude, km: 0);
    ({double offsetInKm, double atKm}) nearest = (
      offsetInKm: double.infinity,
      atKm: 0,
    );

    for (int i = 1; i < points.length; i++) {
      final found = _project(place, points[i - 1], points[i]);

      if (found.offsetInKm < nearest.offsetInKm) {
        nearest = found;
      }
    }

    return nearest;
  }

  static List<TripPoint> _measured(List<dynamic> coordinates) {
    final points = <TripPoint>[];

    for (final dynamic pair in coordinates) {
      final TripPoint point = (
        latitude: (pair[1] as num).toDouble(),
        longitude: (pair[0] as num).toDouble(),
        km: 0,
      );
      final double km = points.isEmpty
          ? 0
          : points.last.km + _distance(points.last, point);
      points.add((
        latitude: point.latitude,
        longitude: point.longitude,
        km: km,
      ));
    }

    return points;
  }

  /// Garde un point dès que s'en passer éloignerait trop de la route
  /// (Douglas-Peucker).
  static List<TripPoint> _simplify(List<TripPoint> all) {
    final kept = <int>{0, all.length - 1};
    final pending = [(0, all.length - 1)];

    while (pending.isNotEmpty) {
      final (int first, int last) = pending.removeLast();
      double farthest = _toleranceInKm;
      int? index;

      for (int i = first + 1; i < last; i++) {
        final double offset = _project(
          all[i],
          all[first],
          all[last],
        ).offsetInKm;

        if (offset > farthest) {
          farthest = offset;
          index = i;
        }
      }

      if (index != null) {
        kept.add(index);
        pending
          ..add((first, index))
          ..add((index, last));
      }
    }

    return [for (final index in kept.toList()..sort()) all[index]];
  }

  static ({double offsetInKm, double atKm}) _project(
    TripPoint place,
    TripPoint a,
    TripPoint b,
  ) {
    final double scale = cos(a.latitude * pi / 180);
    final double x = (place.longitude - a.longitude) * scale;
    final double y = place.latitude - a.latitude;
    final double dx = (b.longitude - a.longitude) * scale;
    final double dy = b.latitude - a.latitude;
    final double length = dx * dx + dy * dy;
    final double along = length == 0
        ? 0
        : ((x * dx + y * dy) / length).clamp(0, 1).toDouble();
    final double offX = x - along * dx;
    final double offY = y - along * dy;

    return (
      offsetInKm: sqrt(offX * offX + offY * offY) * _kmPerDegree,
      atKm: a.km + along * (b.km - a.km),
    );
  }

  static double _distance(TripPoint a, TripPoint b) =>
      _project(b, a, a).offsetInKm;
}
