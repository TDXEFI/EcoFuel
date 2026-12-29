import 'package:ecofuel/gas_station_list/widget/map/map_chip.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:flutter/material.dart';

/// Passe d'un toucher de sa position à la maison ou au travail.
class SavedPlaceBar extends StatelessWidget {
  const SavedPlaceBar({
    super.key,
    required this.places,
    required this.selected,
    required this.isAroundUser,
    required this.onSelected,
  });

  final List<SavedPlace> places;

  /// `null` autour de l'utilisateur ou d'un lieu cherché à la main.
  final SavedPlace? selected;

  final bool isAroundUser;

  /// Reçoit `null` pour revenir à la position de l'utilisateur.
  final ValueChanged<SavedPlace?> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      spacing: 8,
      children: [
        _chip(
          icon: Icons.my_location,
          label: 'Autour de moi',
          isSelected: isAroundUser,
          onTap: () => onSelected(null),
        ),
        for (final place in places)
          _chip(
            icon: place.icon,
            label: place.label,
            isSelected: place == selected,
            onTap: () => onSelected(place),
          ),
      ],
    ),
  );

  Widget _chip({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) => MapChip(
    isSelected: isSelected,
    onTap: onTap,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [Icon(icon, size: 16), Text(label)],
    ),
  );
}
