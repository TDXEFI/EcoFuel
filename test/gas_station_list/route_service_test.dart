import 'dart:convert';

import 'package:ecofuel/gas_station_list/enum/travel_time.dart';
import 'package:ecofuel/gas_station_list/model/route_result.dart';
import 'package:ecofuel/gas_station_list/service/reachable_area_source.dart';
import 'package:ecofuel/gas_station_list/service/route_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const start = UserCoordinates(latitude: 45.90235, longitude: 4.81425);
  const failure = '{"error":"panne"}';
  const triangle = '[[[4.80,45.80],[4.90,45.80],[4.85,45.95],[4.80,45.80]]]';

  late List<Uri> asked;

  setUp(() => asked = []);

  http.Client answering({required String ign, required String osm}) =>
      MockClient((request) async {
        asked.add(request.url);
        final body = request.url.host == 'data.geopf.fr' ? ign : osm;

        return http.Response(body, body == failure ? 500 : 200);
      });

  Future<RouteResult> fetch({required String ign, required String osm}) =>
      RouteService(
        client: answering(ign: ign, osm: osm),
      ).fetchRoute(
        start: start,
        destinationLatitude: 45.893,
        destinationLongitude: 4.822,
      );

  const ignDetour = '{"distance":29100,"duration":1422}';
  const osmStreet = '{"trip":{"summary":{"length":2.4,"time":522}}}';

  test('écarte le détour par l\'autoroute la plus proche', () async {
    final route = await fetch(ign: ignDetour, osm: osmStreet);

    expect(route.distanceInKm, 2.4);
    expect(route.durationInMinutes, closeTo(8.7, .01));
  });

  test('garde l\'IGN quand il est plus rapide ou seul à répondre', () async {
    const ign = '{"distance":900,"duration":150}';

    expect((await fetch(ign: ign, osm: osmStreet)).durationInMinutes, 2.5);
    expect((await fetch(ign: ign, osm: failure)).distanceInKm, .9);
  });

  test('part d\'une vraie rue et place la longitude en premier', () async {
    await fetch(ign: ignDetour, osm: osmStreet);

    final ign = asked.firstWhere((uri) => uri.host == 'data.geopf.fr');
    final osm = asked.firstWhere((uri) => uri != ign);
    final request = jsonDecode(osm.queryParameters['json']!) as Map;

    expect(ign.queryParameters['start'], '4.81425,45.90235');
    expect(request['locations'][0]['search_filter'], {
      'max_road_class': 'trunk',
      'exclude_ramp': true,
    });
    expect(request['locations'][1], {'lat': 45.893, 'lon': 4.822});
  });

  test('n\'attend pas un moteur qui traîne, sauf devant un détour', () async {
    Future<RouteResult> slowOsm(String ign) =>
        RouteService(
          client: MockClient((request) async {
            if (request.url.host == 'data.geopf.fr') {
              return http.Response(ign, 200);
            }

            await Future<void>.delayed(const Duration(milliseconds: 2500));

            return http.Response(osmStreet, 200);
          }),
        ).fetchRoute(
          start: start,
          destinationLatitude: 45.893,
          destinationLongitude: 4.822,
        );

    final watch = Stopwatch()..start();
    final results = await Future.wait([
      slowOsm('{"distance":2000,"duration":540}').whenComplete(watch.stop),
      slowOsm(ignDetour),
    ]);

    expect(results.first.distanceInKm, 2);
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    expect(results.last.distanceInKm, 2.4);
  });

  test('échoue quand aucun moteur ne répond', () {
    expect(fetch(ign: failure, osm: failure), throwsException);
    expect(fetch(ign: '{}', osm: '{}'), throwsException);
  });

  test('cherche la zone depuis la rue, puis à l\'IGN en secours', () async {
    const osm =
        '{"features":[{"geometry":{"type":"Polygon","coordinates":$triangle}}]}';
    const ign = '{"geometry":{"type":"Polygon","coordinates":$triangle}}';

    for (final body in [osm, failure]) {
      asked.clear();
      final area = await OnlineReachableAreaSource(
        client: answering(ign: ign, osm: body),
      ).around(start, TravelTime.tenMinutes);

      expect(area?.outline, hasLength(4));
      expect(asked, hasLength(body == osm ? 1 : 2));
    }
  });
}
