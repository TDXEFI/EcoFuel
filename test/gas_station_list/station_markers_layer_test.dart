import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/widget/map/smooth_wheel_zoom.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_cluster.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_marker_color.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_markers_layer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'gas_station_fixture.dart';

void main() {
  final station = buildGasStation(id: 'a', price: 1.897, distanceInKm: 1);
  final cluster = StationCluster((
    station: station,
    color: StationMarkerColor.cheapest,
  ));
  final at = LatLng(station.latitude, station.longitude);

  Future<MapController> pumpMap(
    WidgetTester tester, {
    ValueChanged<StationCluster>? onTap,
  }) async {
    final controller = MapController();

    await tester.pumpWidget(
      MaterialApp(
        home: SmoothWheelZoom(
          controller: controller,
          minZoom: 5,
          maxZoom: 18,
          child: FlutterMap(
            mapController: controller,
            options: MapOptions(
              initialCenter: at,
              initialZoom: 12,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.scrollWheelZoom,
              ),
            ),
            children: [
              StationMarkersLayer(
                clusters: [cluster],
                fuel: FuelType.e10,
                onTap: onTap ?? (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    return controller;
  }

  testWidgets('un toucher sur le prix ouvre sa station, à côté non', (
    tester,
  ) async {
    final touched = <StationCluster>[];
    await pumpMap(tester, onTap: touched.add);
    final Offset center = tester.getCenter(find.byType(FlutterMap));

    await tester.tapAt(center + const Offset(150, 0));
    await tester.pump(const Duration(milliseconds: 400));
    expect(touched, isEmpty);

    // La pointe est sur la station, le prix juste au-dessus.
    await tester.tapAt(center - const Offset(0, 24));
    await tester.pump(const Duration(milliseconds: 400));
    expect(touched, [cluster]);
  });

  testWidgets('le prix est annoncé aux lecteurs d\'écran', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpMap(tester);

    expect(find.semantics.byLabel(RegExp('1,897 €')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('la molette glisse vers son zoom sans bouger le curseur', (
    tester,
  ) async {
    final controller = await pumpMap(tester);
    final Offset cursor =
        tester.getCenter(find.byType(FlutterMap)) + const Offset(100, 60);
    final LatLng under = controller.camera.screenOffsetToLatLng(cursor);
    final pointer = TestPointer(1, PointerDeviceKind.mouse)..hover(cursor);

    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -250)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(controller.camera.zoom, inExclusiveRange(12, 13));

    await tester.pumpAndSettle();

    expect(controller.camera.zoom, closeTo(13, 0.001));
    final LatLng after = controller.camera.screenOffsetToLatLng(cursor);
    expect(after.latitude, closeTo(under.latitude, 0.0001));
    expect(after.longitude, closeTo(under.longitude, 0.0001));
  });
}
