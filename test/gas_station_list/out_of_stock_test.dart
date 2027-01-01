import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/gas_station_sort_criterion.dart';
import 'package:ecofuel/gas_station_list/formatter/out_of_stock_formatter.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/gas_station_group.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card_list.dart';
import 'package:ecofuel/gas_station_list/widget/map/map_station_selection.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_marker_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gas_station_fixture.dart';

void main() {
  final now = DateTime(2027, 1, 1, 19);

  GasStation read(String since, {double? price}) => GasStation.fromJson({
    'id': 1,
    'geom': {'lat': 45.75, 'lon': 4.84},
    'gazole_prix': price,
    'carburants_rupture_temporaire': 'Gazole',
    'gazole_rupture_debut': since,
  }, now: now)!;

  final missingNear = buildGasStation(
    id: 'vide',
    price: null,
    distanceInKm: 1,
    isOut: true,
    outSince: DateTime(2026, 12, 27, 17),
  );
  final missingFar = buildGasStation(
    id: 'vide-loin',
    price: null,
    distanceInKm: 9,
    isOut: true,
  );
  final longOut = buildGasStation(
    id: 'jamais',
    price: null,
    distanceInKm: 1,
    isOut: true,
    isLongOut: true,
  );
  final priced = buildGasStation(id: 'pleine', price: 1.9, distanceInKm: 5);

  test('lit le début de la rupture, et écarte celles de plus d\'un mois', () {
    final recent = read('2026-12-27T17:14:16+00:00');

    expect(recent.isMissing(FuelType.diesel), isTrue);
    expect(
      recent.outOfStockSinceFor(FuelType.diesel),
      DateTime.utc(2026, 12, 27, 16, 14, 16),
    );
    expect(
      read('2022-09-29T08:43:55+00:00').isMissing(FuelType.diesel),
      isFalse,
    );
  });

  test('un prix publié l\'emporte sur une rupture', () {
    expect(
      read('2026-12-27T17:14:16+00:00', price: 1.9).isMissing(FuelType.diesel),
      isFalse,
    );
  });

  test('la date donne l\'année quand elle est ancienne', () {
    String format(DateTime? since) =>
        OutOfStockFormatter.format(since, now: now);

    expect(format(null), 'En rupture');
    expect(format(DateTime(2026, 12, 27)), 'En rupture depuis le 27/12');
    expect(format(DateTime(2022, 9, 29)), 'En rupture depuis le 29/09/2022');
  });

  for (final criterion in GasStationSortCriterion.values) {
    test('les ruptures ferment la liste, tri ${criterion.name}', () {
      final groups = GasStationGrouper.forDisplay(
        [missingFar, longOut, missingNear, priced],
        fuel: FuelType.e10,
        sortCriterion: criterion,
      );

      expect(
        [for (final group in groups) group.representative.id],
        ['pleine', 'vide', 'vide-loin'],
      );
    });
  }

  test('sur la carte, en gris, sous les autres et jamais la moins chère', () {
    final selection = MapStationSelection(
      stations: [missingNear, longOut, priced],
      fuel: FuelType.e10,
      limit: 1,
    );

    expect(
      [for (final entry in selection.markerEntries) entry.station.id],
      ['vide', 'pleine'],
    );
    expect(selection.markerEntries.first.color, StationMarkerColor.unknown);
    expect(selection.cheapest?.id, 'pleine');
  });

  Future<void> pumpList(WidgetTester tester, List<GasStation> stations) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                GasStationCardList(
                  groups: [
                    for (final station in stations) GasStationGroup([station]),
                  ],
                  fuel: FuelType.e10,
                  peekKey: const Key('peek'),
                  onStationTap: (station, {required isCheapest}) {},
                ),
              ],
            ),
          ),
        ),
      );

  testWidgets('la carte dit la rupture sans la vanter', (tester) async {
    await pumpList(tester, [priced, missingNear]);

    expect(find.textContaining('E10 : en rupture depuis le 27/12'), findsOne);
    expect(find.textContaining('Le moins cher'), findsOne);
  });

  testWidgets('une zone toute en rupture s\'affiche', (tester) async {
    await pumpList(tester, [missingNear, missingFar]);

    expect(find.textContaining('en rupture'), findsNWidgets(2));
    expect(find.textContaining('Le moins cher'), findsNothing);
  });
}
