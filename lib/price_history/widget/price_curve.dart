import 'dart:math';

import 'package:ecofuel/gas_station_list/formatter/price_text.dart';
import 'package:ecofuel/price_history/model/price_window.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// La courbe en escalier : un prix vaut jusqu'au suivant. Un toucher, un
/// glisser ou la souris y choisissent un instant.
class PriceCurve extends StatefulWidget {
  const PriceCurve({
    super.key,
    required this.window,
    required this.selected,
    required this.onSelected,
  });

  final PriceWindow window;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelected;

  @override
  State<PriceCurve> createState() => _PriceCurveState();
}

class _PriceCurveState extends State<PriceCurve> {
  static const double _height = 150;
  static const Duration _drawing = Duration(milliseconds: 500);

  final GlobalKey _surface = GlobalKey();

  void _select(Offset position) {
    final double? width = _surface.currentContext?.size?.width;

    if (width != null && width > 0) {
      widget.onSelected(widget.window.instantAt(position.dx / width));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final TextStyle labelStyle = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: colors.onSurfaceSubtle,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.precise,
      onHover: (event) => _select(event.localPosition),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _select(details.localPosition),
        onHorizontalDragStart: (details) => _select(details.localPosition),
        onHorizontalDragUpdate: (details) => _select(details.localPosition),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : _drawing,
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => CustomPaint(
            key: _surface,
            size: const Size(double.infinity, _height),
            painter: _PriceCurvePainter(
              window: widget.window,
              selected: widget.selected,
              progress: progress,
              colors: colors,
              labelStyle: labelStyle,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.4),
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceCurvePainter extends CustomPainter {
  const _PriceCurvePainter({
    required this.window,
    required this.selected,
    required this.progress,
    required this.colors,
    required this.labelStyle,
    required this.textScaler,
  });

  /// Place des étiquettes de prix, au-dessus et au-dessous de la courbe.
  static const double _margin = 26;

  /// Écart minimal de haut en bas : un prix qui varie d'un demi-centime ne
  /// doit pas dessiner une montagne.
  static const double _minSpread = .02;

  static const double _dash = 4;

  final PriceWindow window;
  final DateTime? selected;
  final double progress;
  final AppColors colors;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final double? low = window.lowest?.price;
    final double? high = window.highest?.price;

    if (low == null || high == null) {
      return;
    }

    final double middle = (low + high) / 2;
    final double spread = max(high - low, _minSpread);

    double x(DateTime instant) => window.fractionOf(instant) * size.width;
    double y(double price) =>
        size.height / 2 -
        (price - middle) / spread * (size.height - 2 * _margin);

    _paintLevel(canvas, size, high, y(high), isAbove: true);

    if (low != high) {
      _paintLevel(canvas, size, low, y(low), isAbove: false);
    }

    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    _paintSteps(canvas, size, x, y);
    canvas.restore();

    if (selected case final DateTime instant) {
      _paintSelection(canvas, size, x(instant), window.priceAt(instant), y);
    }
  }

  void _paintLevel(
    Canvas canvas,
    Size size,
    double price,
    double top, {
    required bool isAbove,
  }) {
    canvas.drawLine(
      Offset(0, top),
      Offset(size.width, top),
      Paint()..color = colors.outline,
    );

    final TextPainter label = TextPainter(
      text: TextSpan(text: PriceText.euros(price), style: labelStyle),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();

    label
      ..paint(canvas, Offset(0, isAbove ? top - label.height - 4 : top + 4))
      ..dispose();
  }

  void _paintSteps(
    Canvas canvas,
    Size size,
    double Function(DateTime) x,
    double Function(double) y,
  ) {
    final Paint line = Paint()
      ..color = colors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final Paint fill = Paint()..color = colors.primary.withValues(alpha: .1);
    final Paint unseen = Paint()
      ..color = colors.onSurfaceFaint
      ..strokeWidth = 1.5;

    for (final (index, step) in window.steps.indexed) {
      final double left = x(step.from);
      final double right = x(step.to);
      final double top = y(step.price);

      canvas
        ..drawRect(Rect.fromLTRB(left, top, right, size.height), fill)
        ..drawLine(Offset(left, top), Offset(right, top), line);

      if (index + 1 == window.steps.length) {
        canvas.drawCircle(
          Offset(right - 4, top),
          4,
          Paint()..color = colors.primary,
        );

        continue;
      }

      final PriceStep next = window.steps[index + 1];
      final double nextLeft = x(next.from);

      if (next.from.isAfter(step.to)) {
        for (double dash = right; dash < nextLeft; dash += 2 * _dash) {
          canvas.drawLine(
            Offset(dash, top),
            Offset(min(dash + _dash, nextLeft), top),
            unseen,
          );
        }
      }

      canvas.drawLine(
        Offset(nextLeft, top),
        Offset(nextLeft, y(next.price)),
        line,
      );
    }
  }

  void _paintSelection(
    Canvas canvas,
    Size size,
    double left,
    double? price,
    double Function(double) y,
  ) {
    canvas.drawLine(
      Offset(left, 0),
      Offset(left, size.height),
      Paint()
        ..color = colors.onSurfaceSubtle
        ..strokeWidth = 1,
    );

    if (price != null) {
      canvas
        ..drawCircle(Offset(left, y(price)), 7, Paint()..color = colors.surface)
        ..drawCircle(
          Offset(left, y(price)),
          5,
          Paint()..color = colors.onSurface,
        );
    }
  }

  @override
  bool shouldRepaint(_PriceCurvePainter oldDelegate) =>
      oldDelegate.window != window ||
      oldDelegate.selected != selected ||
      oldDelegate.progress != progress ||
      oldDelegate.colors != colors ||
      oldDelegate.textScaler != textScaler;
}
