import 'dart:async';

import 'package:flutter_map/flutter_map.dart';

/// Espace les demandes de tuiles pendant un geste, sans jamais perdre la
/// dernière : la fin du geste passe toujours.
///
/// Un par couche de tuiles, chacune ayant son propre rythme.
TileUpdateTransformer calmTileUpdates({
  Duration interval = const Duration(milliseconds: 120),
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
          time.difference(previous) < interval) {
        return;
      }

      last = time;
      sink.add(event);
    },
  );
}

bool _isMidGesture(MapEvent event) =>
    event is MapEventMove &&
    const {
      MapEventSource.onDrag,
      MapEventSource.onMultiFinger,
      MapEventSource.flingAnimationController,
    }.contains(event.source);
