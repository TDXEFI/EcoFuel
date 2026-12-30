import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Étiquette de prix d'une station ou d'un groupe, telle qu'affichée.
@immutable
class StationMarkerLook {
  const StationMarkerLook({
    required this.text,
    required this.color,
    required this.isBest,
    this.count = 1,
  });

  final String text;
  final Color color;

  /// La moins chère : pleine et plus grande, pour sauter aux yeux.
  final bool isBest;

  /// Nombre de stations regroupées sous l'étiquette.
  final int count;

  @override
  bool operator ==(Object other) =>
      other is StationMarkerLook &&
      other.text == text &&
      other.color == color &&
      other.isBest == isBest &&
      other.count == count;

  @override
  int get hashCode => Object.hash(text, color, isBest, count);
}

/// Une étiquette dessinée une fois pour toutes. Pendant un zoom, la carte ne
/// fait que déplacer l'image, au lieu de remettre chaque texte en page.
class StationMarkerImage {
  StationMarkerImage._({
    required this.image,
    required this.size,
    required this.tip,
    required this.bubble,
  });

  factory StationMarkerImage.draw(
    StationMarkerLook look, {
    required double pixelRatio,
    required TextScaler textScaler,
    String? fontFamily,
  }) {
    final TextPainter price = _layout(
      look.text,
      size: look.isBest ? 15 : 13,
      color: look.isBest ? _white : _ink,
      textScaler: textScaler,
      fontFamily: fontFamily,
    );
    final Rect bubble =
        const Offset(_margin, _margin) &
        Size(price.width + 20, price.height + (look.isBest ? 14 : 11));
    final Offset tip = Offset(bubble.center.dx, bubble.bottom + _tail);
    final Size size = Size(bubble.right + _margin, tip.dy + _margin);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixelRatio);
    _paintBubble(canvas, bubble, tip, look);
    price.paint(
      canvas,
      bubble.center - Offset(price.width / 2, price.height / 2),
    );

    if (look.count > 1) {
      _paintCount(canvas, bubble.topRight, look.count, fontFamily);
    }

    price.dispose();

    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = picture.toImageSync(
      (size.width * pixelRatio).ceil(),
      (size.height * pixelRatio).ceil(),
    );
    picture.dispose();

    return StationMarkerImage._(
      image: image,
      size: size,
      tip: tip,
      bubble: bubble,
    );
  }

  /// Place pour l'ombre et la pastille du nombre.
  static const double _margin = 12;
  static const double _tail = 8;
  static const double _countRadius = 10;

  // Les mêmes dans les deux thèmes : le prix se lit sur du blanc.
  static const Color _white = Color.fromRGBO(255, 255, 255, 1);
  static const Color _ink = Color.fromRGBO(14, 18, 17, 1);

  final ui.Image image;
  final Size size;

  /// Pointe de l'étiquette, posée sur la station.
  final Offset tip;

  final Rect bubble;

  void dispose() => image.dispose();

  static TextPainter _layout(
    String text, {
    required double size,
    required Color color,
    required TextScaler textScaler,
    String? fontFamily,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout();

  static void _paintBubble(
    Canvas canvas,
    Rect bubble,
    Offset tip,
    StationMarkerLook look,
  ) {
    final Path shape = Path.combine(
      PathOperation.union,
      Path()
        ..addRRect(RRect.fromRectAndRadius(bubble, const Radius.circular(11))),
      Path()
        ..moveTo(tip.dx - 8, bubble.bottom - 1)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(tip.dx + 8, bubble.bottom - 1)
        ..close(),
    );

    canvas
      ..drawPath(
        shape.shift(const Offset(0, 2)),
        Paint()
          ..color = _ink.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(shape, Paint()..color = look.isBest ? look.color : _white)
      ..drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..color = look.isBest ? _white : look.color,
      );
  }

  static void _paintCount(
    Canvas canvas,
    Offset center,
    int count,
    String? fontFamily,
  ) {
    final TextPainter text = _layout(
      '$count',
      size: 11,
      color: _white,
      textScaler: TextScaler.noScaling,
      fontFamily: fontFamily,
    );

    canvas
      ..drawCircle(center, _countRadius, Paint()..color = _white)
      ..drawCircle(center, _countRadius - 1.5, Paint()..color = _ink);
    text
      ..paint(canvas, center - Offset(text.width / 2, text.height / 2))
      ..dispose();
  }
}
