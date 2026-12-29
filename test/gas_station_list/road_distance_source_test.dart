import 'dart:convert';

import 'package:ecofuel/gas_station_list/service/road_distance_source.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'gas_station_fixture.dart';

void main() {
  const home = UserCoordinates(latitude: 45.795, longitude: 4.846);
  const away = UserCoordinates(latitude: 45.82, longitude: 4.846);

  final stations = [
    for (int i = 0; i < 60; i++)
      buildGasStation(id: '$i', price: 1.7, distanceInKm: 1),
  ];

  Future<T> online<T>(
    Future<T> Function() body, {
    required List<int> asked,
    int status = 200,
  }) => http.runWithClient(
    body,
    () => MockClient((request) async {
      final json = jsonDecode(request.url.queryParameters['json']!) as Map;
      final targets = json['targets'] as List;
      asked.add(targets.length);

      return http.Response(
        jsonEncode({
          'sources_to_targets': [
            [
              for (int i = 0; i < targets.length; i++)
                {'distance': i == 1 ? null : 2.4},
            ],
          ],
        }),
        status,
      );
    }),
  );

  test('donne la route, le vol d\'oiseau à défaut', () async {
    final asked = <int>[];
    final measured = await online(
      () => OnlineRoadDistances().measure(home, stations),
      asked: asked,
    );

    expect(asked, [50, 10]);
    expect(measured.first.travelDistanceInKm, 2.4);
    expect(measured[1].travelDistanceInKm, 1);
  });

  test('ne redemande rien à l\'arrêt, tout après un déplacement', () async {
    final asked = <int>[];
    final source = OnlineRoadDistances();

    await online(asked: asked, () async {
      final two = [stations[0], stations[2]];
      await source.measure(home, two);
      asked.clear();
      await source.measure(home, [stations[0]]);
      expect(asked, isEmpty);
      await source.measure(away, two);
      expect(asked, [2]);
    });
  });

  test('garde les stations quand le service tombe', () async {
    final measured = await http.runWithClient(
      () => OnlineRoadDistances().measure(home, stations),
      () => MockClient((_) async => http.Response('non', 503)),
    );

    expect(measured, hasLength(60));
    expect(measured.first.travelDistanceInKm, 1);
  });
}
