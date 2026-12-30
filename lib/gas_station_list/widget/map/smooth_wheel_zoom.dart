import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Zoom à la molette et au pavé tactile qui glisse jusqu'à sa cible, au lieu
/// de sauter d'un cran à l'autre. Le point sous le curseur ne bouge pas.
class SmoothWheelZoom extends StatefulWidget {
  const SmoothWheelZoom({
    super.key,
    required this.controller,
    required this.minZoom,
    required this.maxZoom,
    required this.child,
  });

  final MapController controller;
  final double minZoom;
  final double maxZoom;
  final Widget child;

  @override
  State<SmoothWheelZoom> createState() => _SmoothWheelZoomState();
}

class _SmoothWheelZoomState extends State<SmoothWheelZoom>
    with SingleTickerProviderStateMixin {
  static const double _zoomPerPixel = 0.004;

  /// Temps pour couvrir les deux tiers du chemin restant.
  static const double _easingInMs = 70;

  static const double _closeEnough = 0.003;

  late final Ticker _ticker = createTicker(_onTick);

  double _target = 0;
  Offset _focus = Offset.zero;
  Duration _lastTick = Duration.zero;

  @override
  void dispose() {
    _ticker.dispose();

    super.dispose();
  }

  void _onSignal(PointerSignalEvent event) {
    final double? change = switch (event) {
      PointerScrollEvent(:final scrollDelta) => -scrollDelta.dy * _zoomPerPixel,
      PointerScaleEvent(:final scale) => math.log(scale) / math.ln2,
      _ => null,
    };

    if (change != null) {
      GestureBinding.instance.pointerSignalResolver.register(
        event,
        (_) => _zoomBy(change, event.localPosition),
      );
    }
  }

  void _zoomBy(double change, Offset focus) {
    final double from = _ticker.isActive
        ? _target
        : widget.controller.camera.zoom;

    _target = (from + change).clamp(widget.minZoom, widget.maxZoom);
    _focus = focus;

    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final double ms = (elapsed - _lastTick).inMicroseconds / 1000;
    _lastTick = elapsed;

    final MapCamera camera = widget.controller.camera;
    final double left = _target - camera.zoom;
    final bool isDone = left.abs() < _closeEnough;
    final double zoom = isDone
        ? _target
        : camera.zoom + left * (1 - math.exp(-ms / _easingInMs));

    final Offset fromCenter = _focus - camera.size.center(Offset.zero);
    final double scale = math.pow(2, zoom - camera.zoom).toDouble();
    final Offset center =
        (camera.projectAtZoom(camera.center) + fromCenter) * scale - fromCenter;

    widget.controller.move(camera.unprojectAtZoom(center, zoom), zoom);

    if (isDone) {
      _ticker.stop();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerSignal: _onSignal,
    // Un doigt posé reprend la main sur le glissement.
    onPointerDown: (_) => _ticker.stop(),
    child: widget.child,
  );
}
