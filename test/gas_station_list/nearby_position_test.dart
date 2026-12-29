import 'package:ecofuel/gas_station_list/model/live_position.dart';
import 'package:ecofuel/gas_station_list/model/nearby_stations.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_gas_station_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  UserCoordinates fix(double latitude, double accuracy, {DateTime? at}) =>
      UserCoordinates(
        latitude: latitude,
        longitude: 4.82,
        accuracyInMeters: accuracy,
        locatedAt: at ?? DateTime.now(),
      );

  test('recharge quand le GPS corrige une première position vague', () async {
    final nearby = NearbyStations(FakeGasStationService())
      ..userCoordinates = fix(45.80, 2000);

    nearby.correctWith(fix(45.89, 15));
    expect(nearby.isLoading, isFalse);
    expect(nearby.userCoordinates!.latitude, 45.89);

    nearby.correctWith(fix(45.95, 15));
    expect(nearby.userCoordinates!.latitude, 45.89);
    await pumpEventQueue();
  });

  test('le GPS immobile garde son point à jour', () async {
    final now = DateTime.now();
    final live = LivePosition(
      () => Stream.fromIterable([
        fix(45.89, 15, at: now.subtract(const Duration(minutes: 5))),
        fix(45.89, 15, at: now),
      ]),
    )..start();
    await pumpEventQueue();

    expect(live.confirmed!.locatedAt, now);
    live.dispose();
  });
}
