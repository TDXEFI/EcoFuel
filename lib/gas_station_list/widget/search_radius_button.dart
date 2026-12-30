import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Bouton carré ouvrant le choix du rayon de recherche.
class SearchRadiusButton extends StatelessWidget {
  const SearchRadiusButton({
    super.key,
    required this.selectedRadius,
    required this.onRadiusChanged,
  });

  static const double _size = 42;
  static const double _radius = 12;

  final SearchRadius selectedRadius;
  final ValueChanged<SearchRadius> onRadiusChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Rayon de recherche : ${selectedRadius.label}',
      child: PopupMenuButton<SearchRadius>(
        initialValue: selectedRadius,
        onSelected: onRadiusChanged,
        tooltip: 'Changer le rayon',
        position: PopupMenuPosition.under,
        itemBuilder: (context) => [
          for (final radius in SearchRadius.values)
            PopupMenuItem<SearchRadius>(
              value: radius,
              child: Text(radius.label),
            ),
        ],
        // Le bouton dessine lui-même son fond : le rembourrage par défaut du
        // PopupMenuButton déborderait du carré.
        padding: EdgeInsets.zero,
        child: Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            color: context.colors.surfaceMuted,
            borderRadius: BorderRadius.circular(_radius),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          // Le rayon s'affiche en clair : une icône de cible se confondait
          // avec le recentrage de la carte.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              selectedRadius.label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
