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
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              blue.withValues(alpha: 0.38),
              blue.withValues(alpha: 0.16),
              blue.withValues(alpha: 0),
            ],
            stops: const [0.3, 0.65, 1],
          ),
        ),
        child: Center(
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
