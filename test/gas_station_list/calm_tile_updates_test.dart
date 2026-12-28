import 'dart:async';

import 'package:ecofuel/gas_station_list/widget/map/calm_tile_updates.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('espace les tuiles d\'un geste et garde toujours sa fin', () async {
    final camera = MapCamera.initialCamera(const MapOptions());
    var time = DateTime(2026);
    final events = StreamController<TileUpdateEvent>(sync: true);
    final passed = <MapEvent>[];
    events.stream
        .transform(calmTileUpdates(now: () => time))
        .listen((event) => passed.add(event.mapEvent));

    MapEventMove move(MapEventSource source) =>
        MapEventMove(source: source, oldCamera: camera, camera: camera);
    void send(MapEvent event) => events.add(TileUpdateEvent(mapEvent: event));

    send(move(MapEventSource.onMultiFinger));
    time = time.add(const Duration(milliseconds: 50));
    send(move(MapEventSource.onMultiFinger));
    expect(passed, hasLength(1));

    time = time.add(const Duration(milliseconds: 80));
    send(move(MapEventSource.onMultiFinger));
    expect(passed, hasLength(2));

    send(
      MapEventMoveEnd(source: MapEventSource.multiFingerEnd, camera: camera),
    );
    send(move(MapEventSource.mapController));
    expect(passed, hasLength(4));

    send(
      MapEventTap(
        tapPosition: const LatLng(0, 0),
        source: MapEventSource.tap,
        camera: camera,
      ),
    );
    expect(passed, hasLength(4));
    await events.close();
  });
}
