import 'dart:convert';

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/service/gas_station_service.dart';
import 'package:ecofuel/gas_station_list/service/station_brand_directory.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Faux service de l'État : [total] stations alignées vers l'est.
class _FakeWeb {
  _FakeWeb({required this.total});

  final int total;
  final List<Uri> priceCalls = [];

  Future<http.Response> handle(http.Request request) async {
    final Map<String, String> query = request.url.queryParameters;

    priceCalls.add(request.url);

    final int offset = int.parse(query['offset']!);
    final int limit = int.parse(query['limit']!);

    return http.Response(
      jsonEncode({
        'total_count': total,
        'results': [
          for (int i = offset; i < total && i < offset + limit; i++)
            {
              'id': i,
              'geom': {'lat': 45.75, 'lon': 4.84 + i * 0.001},
              'distance_m': i * 78,
              'gazole_prix': 1.9 - i * 0.001,
              'carburants_rupture_temporaire': 'SP95;E85',
            },
        ],
      }),
      200,
    );
  }
}

void main() {
  const lyon = UserCoordinates(latitude: 45.75, longitude: 4.84);

  GasStationService buildService() =>
      GasStationService(const FixedUserLocator(lyon), const _FixedBrands());

  Future<T> withWeb<T>(_FakeWeb web, Future<T> Function() body) =>
      http.runWithClient(body, () => MockClient(web.handle));

  test('récupère toutes les pages du rayon choisi', () async {
    final web = _FakeWeb(total: 250);
    final stations = await withWeb(
      web,
      () => buildService().fetchNearbyStations(radius: SearchRadius.thirtyKm),
    );

    expect(web.priceCalls.map((uri) => uri.queryParameters['offset']), [
      '0',
      '100',
      '200',
    ]);
    expect(
      web.priceCalls.first.queryParameters['where'],
      "within_distance(geom,geom'POINT(4.84 45.75)',30km)",
    );
    expect(stations, hasLength(250));
    expect(stations.first.outOfStockFuels, {FuelType.sp95, FuelType.e85});
  });

  test('nomme chaque station par son identifiant', () async {
    final stations = await withWeb(
      _FakeWeb(total: 3),
      () => buildService().fetchNearbyStations(radius: SearchRadius.fiveKm),
    );

    expect(stations.map((station) => station.brand), [null, 'Leclerc', null]);
  });
}

class _FixedBrands implements StationBrandDirectory {
  const _FixedBrands();

  @override
  Future<Map<String, String>> brandsById() async => const {'1': 'Leclerc'};
}
