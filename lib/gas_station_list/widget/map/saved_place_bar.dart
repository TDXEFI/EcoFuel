import 'package:ecofuel/gas_station_list/widget/map/map_location_pill.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Maison et travail, à côté du lieu cherché. Retoucher celui qui est choisi
/// ramène autour de l'utilisateur.
class SavedPlaceBar extends StatelessWidget {
  const SavedPlaceBar({
    super.key,
    required this.places,
    required this.selected,
    required this.onSelected,
  });

  static const double _size = 46;

  final List<SavedPlace> places;

  /// `null` autour de l'utilisateur ou d'un lieu cherché à la main.
  final SavedPlace? selected;

  /// Reçoit `null` pour revenir à la position de l'utilisateur.
  final ValueChanged<SavedPlace?> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [for (final place in places) _button(context, place)],
  );

  Widget _button(BuildContext context, SavedPlace place) {
    final bool isSelected = place == selected;
    final BorderRadius borderRadius = BorderRadius.circular(16);

    return Tooltip(
      message: place.label,
      child: Semantics(
        button: true,
        selected: isSelected,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: const [MapLocationPill.floatingShadow],
          ),
          child: Material(
            color: isSelected
                ? context.colors.selected
                : context.colors.surface,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: () => onSelected(isSelected ? null : place),
              borderRadius: borderRadius,
              child: SizedBox.square(
                dimension: _size,
                child: Icon(
                  place.icon,
                  size: 21,
                  color: isSelected
                      ? context.colors.onSelected
                      : context.colors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
