import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Un bout du trajet : on le touche pour choisir une adresse.
class TripPlaceTile extends StatelessWidget {
  const TripPlaceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onCleared,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  /// Revient à la position de l'utilisateur.
  final VoidCallback? onCleared;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceMuted,
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      dense: true,
      onTap: onTap,
      contentPadding: const EdgeInsets.only(left: 14, right: 6),
      leading: Icon(icon, color: context.colors.primary),
      title: Text(
        label,
        style: TextStyle(fontSize: 13, color: context.colors.onSurfaceMuted),
      ),
      subtitle: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: context.colors.onSurface,
        ),
      ),
      trailing: onCleared == null
          ? null
          : IconButton(
              onPressed: onCleared,
              tooltip: 'Partir de ma position',
              icon: const Icon(Icons.close, size: 20),
            ),
    ),
  );
}
