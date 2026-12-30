import 'package:ecofuel/trip/model/trip_corridor.dart';
import 'package:ecofuel/trip/model/trip_route.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plein est puis plein nord, 10 km chacun environ, un point tous les 100 m.
TripRoute _corner() => TripRoute.fromIgn({
  'distance': 20000,
  'duration': 1500,
  'geometry': {
    'coordinates': [
      for (int i = 0; i <= 100; i++) [0.0 + i * 0.0009, 0.0],
      for (int i = 1; i <= 100; i++) [0.09, i * 0.0009],
    ],
  },
})!;

void main() {
  test('allège la route sans perdre son virage', () {
    final TripRoute route = _corner();

    expect(route.points, hasLength(3));
    expect(route.points[1].longitude, closeTo(0.09, 1e-9));
    expect(route.points[1].km, closeTo(10, 0.1));
    expect(route.distanceInKm, 20);
    expect(route.durationInMinutes, 25);
  });

  test('situe un lieu : son écart et le kilomètre du trajet', () {
    final onTheWay = _corner().locate(0.045, 0.099);

    expect(onTheWay.offsetInKm, closeTo(1, 0.05));
    expect(onTheWay.atKm, closeTo(15, 0.1));
    expect(_corner().locate(0.09, 0).offsetInKm, greaterThan(9));
  });

  test('un rectangle fermé par tronçon, vingt par demande', () {
    expect(TripCorridor.conditionsFor(_corner()).single, contains(' or '));

    final long = TripRoute(
      points: [
        for (int i = 0; i <= 45; i++)
          (latitude: 45 + i * 0.1, longitude: 4, km: i * 11),
      ],
      distanceInKm: 500,
      durationInMinutes: 300,
    );
    final List<String> conditions = TripCorridor.conditionsFor(long);

    expect(conditions, hasLength(3));

    final corners = RegExp(r'POLYGON\(\((.+?)\)\)')
        .firstMatch(conditions.first)!
        .group(1)!
        .split(',');
    expect(corners, hasLength(5));
    expect(corners.first, corners.last);
  });

  test('refuse une réponse sans tracé', () {
    expect(TripRoute.fromIgn({'message': 'erreur'}), isNull);
  });
}
