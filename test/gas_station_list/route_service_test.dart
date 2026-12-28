import 'package:ecofuel/gas_station_list/service/route_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const start = UserCoordinates(latitude: 45.795, longitude: 4.846);

  Future<Object?> fetch(http.Response response, [List<Uri>? asked]) =>
      RouteService(
            client: MockClient((request) async {
              asked?.add(request.url);

              return response;
            }),
          )
          .fetchRoute(
            start: start,
            destinationLatitude: 45.805,
            destinationLongitude: 4.859,
          )
          .then<Object?>((route) => route, onError: (Object error) => error);

  group('RouteService', () {
    test('lit la distance et la durée, longitude en premier', () async {
      final asked = <Uri>[];
      final Object? route = await fetch(
        http.Response('{"distance":1697.4,"duration":295.7}', 200),
        asked,
      );

      expect(
        route,
        isA<Object>()
            .having((r) => (r as dynamic).distanceInKm, 'km', closeTo(1.7, .01))
            .having(
              (r) => (r as dynamic).durationInMinutes,
              'min',
              closeTo(4.93, .01),
            ),
      );
      expect(asked.single.queryParameters['start'], '4.846,45.795');
      expect(asked.single.queryParameters['end'], '4.859,45.805');
      expect(asked.single.queryParameters['resource'], 'bdtopo-valhalla');
    });

    test('échoue sans réponse exploitable', () async {
      expect(await fetch(http.Response('non', 500)), isA<Exception>());
      expect(await fetch(http.Response('{}', 200)), isA<FormatException>());
    });
  });
}
