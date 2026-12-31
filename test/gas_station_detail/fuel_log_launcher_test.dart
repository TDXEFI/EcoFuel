import 'package:ecofuel/gas_station_detail/gas_station_detail_page.dart';
import 'package:ecofuel/gas_station_detail/service/fuel_log_launcher.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gas_station_list/gas_station_fixture.dart';

class _FakeLauncher extends FuelLogLauncher {
  _FakeLauncher({required this.isAvailable});

  @override
  final bool isAvailable;

  final List<GasStation> opened = [];

  @override
  Future<bool> open(GasStation station) async {
    opened.add(station);

    return true;
  }
}

void main() {
  final station = buildGasStation(id: 'a', price: 1.897, distanceInKm: 1);

  Future<void> pump(WidgetTester tester, FuelLogLauncher launcher) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GasStationDetailPage(
          station: station,
          fuel: FuelType.e10,
          radius: SearchRadius.fiveKm,
          userCoordinates: null,
          fuelLogLauncher: launcher,
        ),
      ),
    );
    await tester.pump();
  }

  test('donne la station et ses prix en millièmes au carnet', () {
    final uri = FuelLogLauncher.uriFor(station);

    expect(uri.host, 'liguemanager.fr');
    expect(uri.path, '/carnet-de-pleins/noter');
    expect(uri.queryParameters['e10'], '1897');
    expect(uri.queryParameters['station'], contains(station.city));
  });

  testWidgets('le bouton ouvre le carnet pour cette station', (tester) async {
    final launcher = _FakeLauncher(isAvailable: true);
    await pump(tester, launcher);

    await tester.ensureVisible(find.text('J\'ai fait le plein'));
    await tester.pump();
    await tester.tap(find.text('J\'ai fait le plein'));

    expect(launcher.opened, [station]);
  });

  testWidgets('sans carnet, pas de bouton', (tester) async {
    await pump(tester, _FakeLauncher(isAvailable: false));

    expect(find.text('J\'ai fait le plein'), findsNothing);
  });
}
