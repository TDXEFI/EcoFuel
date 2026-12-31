import 'dart:convert';

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/price_history/service/price_history_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../gas_station_list/fake_gas_station_service.dart';
import '../gas_station_list/gas_station_fixture.dart';

void main() {
  final now = DateTime.utc(2026, 12, 31, 12);

  late InMemoryPriceHistoryStore store;
  late PriceHistoryService service;
  late List<Uri> calls;

  setUp(() {
    store = InMemoryPriceHistoryStore();
    service = PriceHistoryService(store);
    calls = [];
  });

  GasStation station(
    double price,
    DateTime updatedAt, {
    String id = '69002006',
  }) => buildGasStation(
    id: id,
    price: price,
    fuel: FuelType.diesel,
    distanceInKm: 1,
    updatedAt: updatedAt,
  );

  Future<OpenedHistory> openWith(GasStation station, {int status = 200}) =>
      http.runWithClient(
        () => service.open(station, now: now),
        () => MockClient((request) async {
          calls.add(request.url);

          return http.Response(
            jsonEncode({
              'results': [
                {
                  'prix_nom': 'Gazole',
                  'prix_maj': '2026-12-23T09:51:56+00:00',
                  'prix_valeur': 1.719,
                },
                {'prix_nom': null, 'prix_maj': null, 'prix_valeur': null},
              ],
            }),
            status,
          );
        }),
      );

  test(
    'amorce la courbe avec le prix de la veille, à l\'heure de Paris',
    () async {
      final opened = await openWith(
        station(1.689, DateTime.utc(2026, 12, 31, 7)),
      );
      final points = opened.prices[FuelType.diesel]!.points;

      expect(opened.isOnline, isTrue);
      expect(points.map((point) => point.price), [1.719, 1.689]);
      expect(points.first.since, DateTime.utc(2026, 12, 23, 8, 51, 56));
      expect(calls.single.host, 'data.economie.gouv.fr');
      expect(calls.single.queryParameters['where'], 'id="69002006"');
    },
  );

  test('hors ligne, garde les prix déjà vus', () async {
    await openWith(station(1.719, DateTime.utc(2026, 12, 23, 8, 51, 56)));

    final opened = await openWith(
      station(1.689, DateTime.utc(2026, 12, 31, 7)),
      status: 503,
    );

    expect(opened.isOnline, isFalse);
    expect(opened.prices[FuelType.diesel]!.points, hasLength(2));
  });

  test('ne note que les stations suivies', () async {
    final fresh = DateTime.utc(2026, 12, 31, 7);

    await service.record([station(1.7, fresh)], now: now);
    expect(store.stored, isEmpty);

    await service.record([station(1.7, fresh)], follow: {'69002006'}, now: now);
    await service.record([station(1.7, fresh)], now: now);
    expect(store.stored.keys, ['69002006']);
    expect(store.saveCount, 1);

    await service.record([
      station(1.68, fresh.add(const Duration(hours: 4))),
    ], now: now);
    expect(store.saveCount, 2);
  });

  test('laisse partir la station la plus anciennement vue', () async {
    for (int index = 0; index < 40; index++) {
      await service.record(
        [station(1.7, now, id: '$index')],
        follow: {'$index'},
        now: now.add(Duration(days: index)),
      );
    }

    await openWith(station(1.7, now));

    expect(store.stored, hasLength(40));
    expect(store.stored.keys, isNot(contains('0')));
    expect(store.stored.keys, contains('69002006'));
  });

  test(
    'n\'envoie pas un identifiant qui n\'est pas celui de l\'État',
    () async {
      await openWith(station(1.7, now, id: '1" or "1"="1'));

      expect(calls, isEmpty);
    },
  );
}
