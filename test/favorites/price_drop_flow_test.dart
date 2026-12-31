import 'package:ecofuel/favorites/favorites_page.dart';
import 'package:ecofuel/favorites/widget/price_change_note.dart';
import 'package:ecofuel/favorites/widget/price_drop_banner.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gas_station_list/fake_gas_station_service.dart';
import '../gas_station_list/gas_station_fixture.dart';

void main() {
  final today = DateTime.now();
  final yesterday = today.subtract(const Duration(days: 1));

  GasStation station(String id, double price, DateTime updatedAt) =>
      buildGasStation(
        id: id,
        price: price,
        distanceInKm: 1,
        brand: id,
        city: 'Genay',
        updatedAt: updatedAt,
      );

  late InMemorySeenPricesStore seenPrices;
  late FakeGasStationService service;

  Future<void> openApp(WidgetTester tester, List<GasStation> stations) async {
    service = FakeGasStationService(stations: stations);

    // Un arbre neuf : l'appli a été fermée entre-temps.
    await tester.pumpWidget(const SizedBox());
    await pumpGasStationListPage(
      tester,
      service,
      favoritesStore: InMemoryFavoriteStationsStore({'Avia', 'Esso'}),
      seenPricesStore: seenPrices,
    );
    await tester.pumpAndSettle();
  }

  setUp(() => seenPrices = InMemorySeenPricesStore());

  testWidgets('annonce la baisse, puis la montre dans les favoris', (
    tester,
  ) async {
    await openApp(tester, [
      station('Avia', 1.719, yesterday),
      station('Esso', 1.689, yesterday),
    ]);
    expect(find.byType(PriceDropBanner), findsNothing);

    await openApp(tester, [
      station('Avia', 1.689, today),
      station('Esso', 1.709, today),
    ]);

    expect(
      find.text('Avia Genay : E10 à 1,689 €, 3\u00A0centimes de moins'),
      findsOneWidget,
    );
    expect(find.byTooltip('Mes favoris, 1 en baisse'), findsOneWidget);

    await tester.tap(find.byType(PriceDropBanner));
    await tester.pumpAndSettle();

    expect(find.byType(FavoritesPage), findsOneWidget);
    expect(find.byType(PriceChangeNote), findsNWidgets(2));
    expect(find.text('3\u00A0centimes de moins'), findsOneWidget);
    expect(find.text('2\u00A0centimes de plus'), findsOneWidget);
    expect(find.textContaining('Vérifié à l\'ouverture'), findsOneWidget);

    await tester.tap(find.text('Carte'));
    await tester.pumpAndSettle();

    expect(find.byType(PriceDropBanner), findsNothing);
    expect(find.byTooltip('Mes favoris'), findsOneWidget);
  });

  testWidgets('le bandeau se referme et compte les autres baisses', (
    tester,
  ) async {
    await openApp(tester, [
      station('Avia', 1.719, yesterday),
      station('Esso', 1.689, yesterday),
    ]);
    await openApp(tester, [
      station('Avia', 1.699, today),
      station('Esso', 1.639, today),
    ]);

    expect(find.textContaining('Esso Genay : E10 à 1,639 €'), findsOneWidget);
    expect(find.text('Et 1 autre baisse dans tes favoris'), findsOneWidget);

    await tester.tap(find.byTooltip('Fermer l\'annonce'));
    await tester.pumpAndSettle();

    expect(find.byType(PriceDropBanner), findsNothing);
    expect(find.byTooltip('Mes favoris, 2 en baisse'), findsOneWidget);
  });

  testWidgets('vérifie aussi au retour au premier plan', (tester) async {
    await openApp(tester, [station('Avia', 1.719, yesterday)]);

    service.stations = [station('Avia', 1.689, today)];
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byType(PriceDropBanner), findsOneWidget);
  });

  testWidgets('le bandeau tient sur un écran de 320 px', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openApp(tester, [station('Avia', 1.719, yesterday)]);
    await openApp(tester, [station('Avia', 1.689, today)]);

    expect(find.byType(PriceDropBanner), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
