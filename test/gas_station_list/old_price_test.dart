import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/gas_station_sort_criterion.dart';
import 'package:ecofuel/gas_station_list/model/effective_price.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/paris_time.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:ecofuel/gas_station_list/widget/map/map_station_selection.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_marker_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 29, 17);

  GasStation station(String id, double price, String updatedAt) =>
      GasStation.fromJson({
        'id': id,
        'adresse': 'Rue $id',
        'ville': 'Genay',
        'geom': {'lat': 45.9, 'lon': 4.83},
        'gazole_prix': price,
        'gazole_maj': updatedAt,
      }, now: now)!;

  final old = station('ancien', 1.5, '2026-12-10T10:00:00+00:00');
  final fresh = station('frais', 1.8, '2026-12-29T10:00:00+00:00');

  test('lit l\'heure de Paris, été comme hiver', () {
    final expected = {
      '2026-12-29T17:36:46+00:00': DateTime.utc(2026, 12, 29, 16, 36, 46),
      '2026-07-14T12:00:00+00:00': DateTime.utc(2026, 7, 14, 10),
      '2026-03-29T01:59:00+00:00': DateTime.utc(2026, 3, 29, 0, 59),
      '2026-03-29T03:00:00+00:00': DateTime.utc(2026, 3, 29, 1),
      '2026-10-25T03:00:00+00:00': DateTime.utc(2026, 10, 25, 2),
    };

    expect({
      for (final text in expected.keys) text: ParisTime.parse(text),
    }, expected);
    expect(ParisTime.parse(null), isNull);
    expect(ParisTime.parse('hier'), isNull);
  });

  test('tient un prix pour ancien après quinze jours', () {
    bool isOld(String updatedAt) =>
        station('s', 1.8, updatedAt).hasOldPrice(FuelType.diesel);

    expect(isOld('2026-12-14T18:01:00+00:00'), isFalse);
    expect(isOld('2026-12-14T17:59:00+00:00'), isTrue);
    expect(old.hasOldPrice(FuelType.e10), isFalse);
  });

  test('un prix ancien ne passe jamais pour le moins cher', () {
    final stations = [old, fresh]
      ..sort(GasStationSortCriterion.price.comparatorFor(FuelType.diesel));

    expect(stations, [fresh, old]);
    expect(EffectivePrice.best([old, fresh], fuel: FuelType.diesel, count: 2), [
      fresh,
      old,
    ]);
    expect(
      MapStationSelection(
        stations: [old, fresh],
        fuel: FuelType.diesel,
        limit: 10,
      ).cheapest,
      fresh,
    );
  });

  test('un prix ancien reste gris sur la carte', () {
    Color colorOf(GasStation station) => StationMarkerColor.forStation(
      station: station,
      stations: [old, fresh],
      fuel: FuelType.diesel,
    );

    expect(colorOf(old), StationMarkerColor.unknown);
    expect(colorOf(fresh), StationMarkerColor.cheapest);
  });

  testWidgets('la carte signale un prix ancien', (tester) async {
    for (final (shown, matcher) in [
      (old, findsOneWidget),
      (fresh, findsNothing),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GasStationCard.standard(shown, fuel: FuelType.diesel),
          ),
        ),
      );

      expect(find.text('Prix ancien, à vérifier'), matcher);
    }
  });
}
