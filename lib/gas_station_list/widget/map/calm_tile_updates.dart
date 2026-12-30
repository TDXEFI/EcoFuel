import 'dart:async';

import 'package:flutter_map/flutter_map.dart';

/// Espace les demandes de tuiles pendant un geste, sans jamais perdre la
/// dernière : la fin du geste passe toujours.
///
/// Pendant un zoom à deux doigts, les demandes s'espacent davantage : les
/// tuiles des zooms traversés ne servent à rien et retardent les bonnes.
///
/// Un par couche de tuiles, chacune ayant son propre rythme.
TileUpdateTransformer calmTileUpdates({
  Duration interval = const Duration(milliseconds: 120),
  Duration pinchInterval = const Duration(milliseconds: 500),
  DateTime Function() now = DateTime.now,
}) {
  DateTime? last;

  return StreamTransformer.fromHandlers(
    handleData: (event, sink) {
      if (event.wasTriggeredByTap()) {
        return;
      }

      final DateTime time = now();
      final DateTime? previous = last;

      if (_isMidGesture(event.mapEvent) &&
          previous != null &&
          time.difference(previous) <
              (_isPinching(event.mapEvent) ? pinchInterval : interval)) {
        return;
      }

      last = time;
      sink.add(event);
    },
  );
}

bool _isPinching(MapEvent event) =>
    event is MapEventMove && event.camera.zoom != event.oldCamera.zoom;

bool _isMidGesture(MapEvent event) =>
    event is MapEventMove &&
    const {
      MapEventSource.onDrag,
      MapEventSource.onMultiFinger,
      MapEventSource.flingAnimationController,
    }.contains(event.source);
