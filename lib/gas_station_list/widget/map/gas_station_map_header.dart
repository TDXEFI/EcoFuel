import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/gas_station_sort_criterion.dart';
import 'package:ecofuel/gas_station_list/enum/travel_time.dart';
import 'package:ecofuel/gas_station_list/model/brand_filter.dart';
import 'package:ecofuel/gas_station_list/model/price_filter.dart';
import 'package:ecofuel/gas_station_list/widget/brand_menu_button.dart';
import 'package:ecofuel/gas_station_list/widget/map/map_chip.dart';
import 'package:ecofuel/gas_station_list/widget/map/map_location_pill.dart';
import 'package:ecofuel/gas_station_list/widget/price_menu_button.dart';
import 'package:ecofuel/gas_station_list/widget/travel_time_button.dart';
import 'package:flutter/material.dart';

/// En-tête de la vue carte, aux valeurs de l'artboard « Carte · cartes
/// flottantes » : des éléments blancs posés sur la carte plutôt qu'un panneau
/// qui la masque.
///
/// Les filtres sont ceux de la liste, resserrés : la piste segmentée des
/// carburants prendrait toute une rangée, elle devient une pastille qui
/// n'affiche que le carburant choisi et ouvre les autres au tap. La marque
/// suit le même modèle.
class GasStationMapHeader extends StatelessWidget {
  const GasStationMapHeader({
    super.key,
    required this.selectedTravelTime,
    required this.onTravelTimeChanged,
    required this.selectedFuel,
    required this.onFuelChanged,
    required this.sortCriterion,
    required this.onSortChanged,
    required this.onPlaceTap,
    required this.brands,
    required this.onBrandChanged,
    this.selectedBrand,
    this.priceFilter,
    this.placeName,
    this.onPlaceCleared,
    this.placeShortcuts,
  });

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(18, 16, 18, 0);
  static const double _gap = 10;
  static const double _chipGap = 8;

  final TravelTime selectedTravelTime;
  final ValueChanged<TravelTime> onTravelTimeChanged;
  final FuelType selectedFuel;
  final ValueChanged<FuelType> onFuelChanged;
  final GasStationSortCriterion sortCriterion;
  final ValueChanged<GasStationSortCriterion> onSortChanged;

  /// Enseignes de la zone proposées au filtre ; `selectedBrand` nul : toutes.
  final List<BrandCount> brands;
  final String? selectedBrand;
  final ValueChanged<String?> onBrandChanged;

  /// Prix maximum ; absent, la pastille n'est pas montrée.
  final PriceFilterChoice? priceFilter;

  /// Lieu cherché ; `null` autour de l'utilisateur.
  final String? placeName;
  final VoidCallback onPlaceTap;

  /// Revient à la position de l'utilisateur.
  final VoidCallback? onPlaceCleared;

  /// Maison et travail ; absents tant qu'aucune adresse n'est gardée.
  final Widget? placeShortcuts;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          Row(
            spacing: _gap,
            children: [
              Expanded(
                child: MapLocationPill(
                  travelTime: selectedTravelTime,
                  placeName: placeName,
                  onTap: onPlaceTap,
                  onCleared: onPlaceCleared,
                ),
              ),
              TravelTimeButton(
                selectedTravelTime: selectedTravelTime,
                onTravelTimeChanged: onTravelTimeChanged,
                isFloating: true,
              ),
            ],
          ),
          ?placeShortcuts,
          // Défile plutôt que de passer à la ligne quand le texte est agrandi :
          // une seconde rangée de pastilles mangerait la carte. Sans découpe,
          // pour ne pas rogner les ombres.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              spacing: _chipGap,
              children: [
                _FuelChip(selected: selectedFuel, onSelected: onFuelChanged),
                if (priceFilter case final PriceFilterChoice choice)
                  PriceMenuButton(
                    choice: choice,
                    child: MapChip(
                      isSelected: choice.selected != null,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Text(PriceMenuButton.labelOf(choice)),
                          const Icon(Icons.expand_more, size: 16),
                        ],
                      ),
                    ),
                  ),
                BrandMenuButton(
                  brands: brands,
                  selectedBrand: selectedBrand,
                  onBrandChanged: onBrandChanged,
                  // Noire dès qu'une marque filtre la carte, pour ne pas
                  // l'oublier.
                  child: MapChip(
                    isSelected: selectedBrand != null,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text(selectedBrand ?? BrandFilter.allBrands),
                        const Icon(Icons.expand_more, size: 16),
                      ],
                    ),
                  ),
                ),
                MapChip(
                  isSelected: sortCriterion == GasStationSortCriterion.distance,
                  onTap: () => onSortChanged(sortCriterion.withDistanceToggled),
                  child: Text(GasStationSortCriterion.distance.label),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FuelChip extends StatelessWidget {
  const _FuelChip({required this.selected, required this.onSelected});

  final FuelType selected;
  final ValueChanged<FuelType> onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carburant : ${selected.label}',
      child: PopupMenuButton<FuelType>(
        initialValue: selected,
        onSelected: onSelected,
        tooltip: 'Changer de carburant',
        position: PopupMenuPosition.under,
        padding: EdgeInsets.zero,
        itemBuilder: (context) => [
          for (final fuel in FuelType.values)
            PopupMenuItem<FuelType>(value: fuel, child: Text(fuel.label)),
        ],
        child: MapChip(
          isSelected: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Text(selected.label),
              const Icon(Icons.expand_more, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
