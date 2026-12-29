import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Repère « vous êtes ici » : un point bordé de blanc dans un halo.
///
/// Immobile à dessein : une pulsation redessinerait la carte en permanence.
Marker buildUserPositionMarker(LatLng position) => Marker(
  point: position,
  width: 72,
  height: 72,
  child: const IgnorePointer(child: UserPositionDot()),
);

class UserPositionDot extends StatelessWidget {
  const UserPositionDot({super.key});

  @override
  Widget build(BuildContext context) {
    final Color blue = context.colors.primary;

    return Semantics(
      label: 'Votre position',
      child: _Halo(
        size: 64,
        color: blue.withValues(alpha: 0.12),
        child: _Halo(
          size: 42,
          color: blue.withValues(alpha: 0.2),
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un aplat plutôt qu'un dégradé, plus lourd à dessiner pendant un zoom.
class _Halo extends StatelessWidget {
  const _Halo({required this.size, required this.color, required this.child});

  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(child: child),
    ),
  );
}
