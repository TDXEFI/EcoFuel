import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  UserCoordinates fix(double accuracy, {Duration age = Duration.zero}) =>
      UserCoordinates(
        latitude: 45.89,
        longitude: 4.82,
        accuracyInMeters: accuracy,
        locatedAt: DateTime.now().subtract(age),
      );

  test('une position vague ne remplace pas une bonne', () {
    final gps = fix(20);
    final antenna = fix(450);

    expect(antenna.orBetter(gps), same(gps));
    expect(gps.orBetter(antenna), same(gps));
  });

  test('une position précise et neuve l\'emporte toujours', () {
    final fresh = fix(60);

    expect(fresh.orBetter(fix(15)), same(fresh));
    expect(fresh.orBetter(null), same(fresh));
  });

  test('à l\'arrêt, une position vague confirme la bonne', () {
    final gps = fix(20, age: const Duration(minutes: 5));

    expect(fix(450).orBetter(gps), same(gps));
  });

  test('une bonne position finit par être périmée', () {
    final antenna = fix(450);

    expect(
      antenna.orBetter(fix(20, age: const Duration(minutes: 20))),
      same(antenna),
    );
  });
}
