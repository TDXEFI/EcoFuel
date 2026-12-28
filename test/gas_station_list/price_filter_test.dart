import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/price_filter.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_gas_station_service.dart';
import 'gas_station_fixture.dart';

void main() {
  final stations = [
    buildGasStation(id: 'a', price: 1.929, distanceInKm: 1),
    buildGasStation(id: 'b', price: 1.95, distanceInKm: 2),
    buildGasStation(id: 'c', price: 2.049, distanceInKm: 3),
  ];

  group('PriceFilter', () {
    test('propose des paliers autour des prix de la zone', () {
      expect(PriceFilter.limitsFor(stations, FuelType.e10), [
        (cents: 195, count: 1),
        (cents: 200, count: 2),
        (cents: 205, count: 3),
      ]);
    });

    test('n\'a pas de palier sans station', () {
      expect(PriceFilter.limitsFor(const [], FuelType.e10), isEmpty);
    });

    test('garde les stations strictement sous le prix', () {
      List<String> under(int? cents) => [
        for (final station in PriceFilter.apply(
          stations,
          fuel: FuelType.e10,
          limitInCents: cents,
        ))
          station.id,
      ];

      expect(under(200), ['a', 'b']);
      expect(under(195), ['a']);
      expect(under(null), ['a', 'b', 'c']);
    });

    test('écrit les prix à la française', () {
      expect(PriceFilter.format(200), '2,00 €');
      expect(PriceFilter.format(95), '0,95 €');
    });
  });

  testWidgets('ne montre que les stations sous le prix choisi', (tester) async {
    final service = FakeGasStationService(stations: stations);

    await pumpGasStationListPage(tester, service);
    await tester.pumpAndSettle();
    await expandStationList(tester);

    expect(find.byType(GasStationCard), findsNWidgets(3));

    await tester.tap(find.text('Tous les prix').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(PopupMenuItem<int>, 'Moins de 2,00 €'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GasStationCard), findsNWidgets(2));
    expect(find.text('2 stations'), findsOneWidget);
    expect(service.callCount, 1);

    // Un autre carburant repart de tous les prix.
    await tester.tap(find.text('Gazole').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('Moins de 2,00 €'), findsNothing);
  });
}
