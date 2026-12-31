import 'package:ecofuel/favorites/model/price_alerts.dart';
import 'package:ecofuel/favorites/model/seen_price.dart';
import 'package:ecofuel/favorites/service/seen_prices_store.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gas_station_list/fake_gas_station_service.dart';
import '../gas_station_list/gas_station_fixture.dart';

void main() {
  final monday = DateTime.utc(2026, 12, 28, 8);
  final tuesday = DateTime.utc(2026, 12, 29, 8);
  final wednesday = DateTime.utc(2026, 12, 30, 8);

  late InMemorySeenPricesStore store;
  late DateTime now;

  setUp(() {
    store = InMemorySeenPricesStore();
    now = wednesday;
  });

  GasStation total(
    double? price,
    DateTime? updatedAt, {
    FuelType fuel = FuelType.diesel,
    bool isOld = false,
  }) => buildGasStation(
    id: '1',
    price: price,
    fuel: fuel,
    distanceInKm: 1,
    brand: 'Total Access',
    city: 'Genay',
    updatedAt: updatedAt,
    isOld: isOld,
  );

  /// Une ouverture de l'appli : tout ce qui est retenu vient du stockage.
  Future<PriceAlerts> openWith(
    GasStation station, {
    Set<FuelType> fuels = const {FuelType.diesel},
    Set<String> favoriteIds = const {'1'},
  }) async {
    final alerts = PriceAlerts(store, clock: () => now);

    await alerts.observe([station], fuels: fuels, favoriteIds: favoriteIds);

    return alerts;
  }

  test('ne dit rien au premier passage', () async {
    final alerts = await openWith(total(1.719, monday));

    expect(alerts.changes, isEmpty);
    expect(alerts.unreadDropCount, 0);
  });

  test('annonce une baisse d\'un centime ou plus', () async {
    await openWith(total(1.719, monday));
    final alerts = await openWith(total(1.689, tuesday));

    expect(
      alerts.bannerDrops.single.sentence,
      'gazole à 1,689 €, 3\u00A0centimes de moins',
    );
    expect(alerts.unreadDropCount, 1);
  });

  test('un centime pile compte, un demi-centime non', () async {
    for (final (price, count) in [(1.679, 1), (1.684, 0)]) {
      store = InMemorySeenPricesStore();
      await openWith(total(1.689, monday));

      expect(
        (await openWith(total(price, tuesday))).bannerDrops,
        hasLength(count),
      );
    }
  });

  test('deux petites baisses finissent par faire un centime', () async {
    await openWith(total(1.700, monday));
    await openWith(total(1.695, tuesday));

    final alerts = await openWith(total(1.690, wednesday));

    expect(alerts.bannerDrops.single.difference, '1\u00A0centime de moins');
  });

  test('une hausse se montre sans bandeau ni pastille', () async {
    await openWith(total(1.689, monday));
    final alerts = await openWith(total(1.709, tuesday));

    expect(alerts.bannerDrops, isEmpty);
    expect(alerts.unreadDropCount, 0);
    expect(
      alerts.changeFor('1', FuelType.diesel)!.difference,
      '2\u00A0centimes de plus',
    );
  });

  test('annonce une baisse après une hausse passée inaperçue', () async {
    await openWith(total(1.700, monday));
    await openWith(total(1.800, tuesday));
    final alerts = await openWith(total(1.750, wednesday));

    expect(alerts.bannerDrops.single.difference, '5\u00A0centimes de moins');
  });

  test('sans nouvelle date, un prix plus bas n\'est pas une baisse', () async {
    await openWith(total(1.719, monday));

    expect((await openWith(total(1.689, monday))).changes, isEmpty);
    expect((await openWith(total(1.689, null))).changes, isEmpty);
  });

  test('un prix ancien n\'alerte pas, puis sert de référence', () async {
    await openWith(total(1.719, monday));

    expect(
      (await openWith(total(1.689, tuesday, isOld: true))).changes,
      isEmpty,
    );

    final alerts = await openWith(total(1.669, wednesday));

    expect(alerts.bannerDrops.single.difference, '2\u00A0centimes de moins');
  });

  test('un favori ajouté part du prix du moment', () async {
    final alerts = PriceAlerts(store, clock: () => now);

    await alerts.startFrom(total(1.719, monday), {FuelType.diesel});
    expect(alerts.changes, isEmpty);

    expect((await openWith(total(1.689, tuesday))).bannerDrops, hasLength(1));
  });

  test('un favori retiré puis remis n\'annonce pas l\'ancien écart', () async {
    await openWith(total(1.719, monday));
    await openWith(total(1.719, monday), favoriteIds: {});

    expect(store.prices, isEmpty);
    expect((await openWith(total(1.689, tuesday))).changes, isEmpty);
  });

  test('changer de carburant ne compare pas deux carburants', () async {
    await openWith(total(1.719, monday));

    final alerts = await openWith(
      total(0.799, tuesday, fuel: FuelType.e85),
      fuels: {FuelType.e85},
    );

    expect(alerts.changes, isEmpty);
    expect(store.prices.keys, ['1/e85']);
  });

  test('le bandeau refermé ne revient pas, la pastille reste', () async {
    await openWith(total(1.719, monday));
    await (await openWith(total(1.689, tuesday))).closeBanner();

    final again = await openWith(total(1.689, tuesday));
    expect(again.bannerDrops, isEmpty);
    expect(again.unreadDropCount, 1);

    final later = await openWith(total(1.669, wednesday));
    expect(later.bannerDrops.single.difference, '2\u00A0centimes de moins');
  });

  test(
    'une baisse lue quitte la pastille, puis la carte un jour après',
    () async {
      await openWith(total(1.719, monday));
      final alerts = await openWith(total(1.689, tuesday));
      await alerts.markRead();

      expect(alerts.unreadDropCount, 0);
      expect(alerts.changes, hasLength(1));

      now = now.add(const Duration(hours: 25));

      expect((await openWith(total(1.689, tuesday))).changes, isEmpty);
    },
  );

  test('sans stockage, compare au moins jusqu\'à la fermeture', () async {
    final alerts = PriceAlerts(_BrokenStore());

    for (final station in [total(1.719, monday), total(1.689, tuesday)]) {
      await alerts.observe(
        [station],
        fuels: {FuelType.diesel},
        favoriteIds: {'1'},
      );
    }

    expect(alerts.bannerDrops, hasLength(1));
  });

  test('se relit tel qu\'il a été écrit', () {
    final seen = SeenPrice(
      reference: 1.719,
      price: 1.689,
      updatedAt: tuesday,
    ).markedRead(wednesday);

    final read = SeenPrice.fromJson(seen.toJson());

    expect(read.toJson(), seen.toJson());
    expect(read.readAt, wednesday);
    expect(read.change, -30);
  });
}

class _BrokenStore implements SeenPricesStore {
  @override
  Future<Map<String, SeenPrice>> load() async => throw Exception('illisible');

  @override
  Future<void> save(Map<String, SeenPrice> prices) async =>
      throw Exception('plein');
}
