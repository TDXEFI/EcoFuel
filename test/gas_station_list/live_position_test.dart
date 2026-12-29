import 'dart:async';

import 'package:ecofuel/gas_station_list/model/live_position.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StreamController<UserCoordinates> gps;
  late LivePosition live;

  UserCoordinates at(double latitude, {double accuracy = 10}) =>
      UserCoordinates(
        latitude: latitude,
        longitude: 4.846,
        accuracyInMeters: accuracy,
      );

  setUp(() {
    gps = StreamController<UserCoordinates>.broadcast(sync: true);
    live = LivePosition(() => gps.stream)..start();
  });

  tearDown(() => gps.close());

  test('suit chaque déplacement, sans trembler sur place', () {
    gps.add(at(45.795));
    gps.add(at(45.79501));
    expect(live.value?.latitude, 45.795);

    gps.add(at(45.7955));
    expect(live.value?.latitude, 45.7955);
    live.dispose();
  });

  test('ignore une position vague et une erreur passagère', () {
    gps.add(at(45.795));
    gps.addError(Exception('signal perdu'));
    gps.add(at(45.82, accuracy: 3000));
    expect(live.value?.latitude, 45.795);

    gps.add(at(45.796));
    expect(live.value?.latitude, 45.796);
    live.dispose();
  });

  test('s\'arrête en arrière-plan et reprend au retour', () {
    expect(gps.hasListener, isTrue);

    live.didChangeAppLifecycleState(AppLifecycleState.paused);
    expect(gps.hasListener, isFalse);

    live.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(gps.hasListener, isTrue);

    live.dispose();
    expect(gps.hasListener, isFalse);
  });
}
