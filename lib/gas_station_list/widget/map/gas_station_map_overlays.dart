import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Commandes posées sur la carte : les favoris et les réglages en bas à gauche, le recentrage
/// en miroir en bas à droite.
///
/// Seuls ses enfants captent les gestes : le reste de la surface laisse passer
/// glissements et zooms jusqu'à la carte.
class GasStationMapOverlays extends StatelessWidget {
  const GasStationMapOverlays({
    super.key,
    required this.onRecenter,
    this.onFavoritesTap,
    this.favoriteDropCount = 0,
    this.onPreferencesTap,
    this.onTripTap,
  });

  final VoidCallback onRecenter;

  /// Ouvre l'écran des favoris ; sans lui, pas de bouton.
  final VoidCallback? onFavoritesTap;

  /// Favoris en baisse pas encore regardés, en pastille sur l'étoile.
  final int favoriteDropCount;

  String get _favoritesTooltip => switch (favoriteDropCount) {
    0 => 'Mes favoris',
    1 => 'Mes favoris, 1 en baisse',
    final int count => 'Mes favoris, $count en baisse',
  };

  /// Ouvre les réglages ; sans lui, pas de bouton.
  final VoidCallback? onPreferencesTap;

  /// Ouvre la recherche le long d'un trajet ; sans lui, pas de bouton.
  final VoidCallback? onTripTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // =============================
        // FAVORIS
        // =============================
        if (onFavoritesTap != null)
          Positioned(
            left: 16,
            bottom: 0,
            child: Badge.count(
              count: favoriteDropCount,
              isLabelVisible: favoriteDropCount > 0,
              backgroundColor: context.colors.success,
              textColor: context.colors.surface,
              child: FloatingActionButton.small(
                heroTag: 'mapFavoritesButton',
                tooltip: _favoritesTooltip,
                onPressed: onFavoritesTap,
                child: const Icon(Icons.star_rounded),
              ),
            ),
          ),

        // =============================
        // TRAJET
        // =============================
        if (onTripTap != null)
          Positioned(
            left: 16,
            bottom: 56,
            child: FloatingActionButton.small(
              heroTag: 'mapTripButton',
              tooltip: 'Sur mon trajet',
              onPressed: onTripTap,
              child: const Icon(Icons.route),
            ),
          ),

        // =============================
        // RÉGLAGES
        // =============================
        if (onPreferencesTap != null)
          Positioned(
            left: 72,
            bottom: 0,
            child: FloatingActionButton.small(
              heroTag: 'mapPreferencesButton',
              tooltip: 'Mes réglages',
              onPressed: onPreferencesTap,
              child: const Icon(Icons.tune_rounded),
            ),
          ),

        // =============================
        // RECENTRER
        // =============================
        Positioned(
          right: 16,
          bottom: 0,
          child: FloatingActionButton.small(
            heroTag: 'mapCenterButton',
            tooltip: 'Recentrer',
            onPressed: onRecenter,
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }
}
