import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/widget/fuel_selector.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:ecofuel/trip/widget/trip_place_tile.dart';
import 'package:flutter/material.dart';

/// Départ, arrivée et carburant.
class TripHeader extends StatelessWidget {
  const TripHeader({
    super.key,
    required this.start,
    required this.end,
    required this.fuel,
    required this.places,
    required this.onStartTap,
    required this.onStartCleared,
    required this.onEndTap,
    required this.onPlaceTap,
    required this.onFuelChanged,
  });

  final SearchPlace? start;
  final SearchPlace? end;
  final FuelType fuel;
  final Map<SavedPlace, SearchPlace> places;
  final VoidCallback onStartTap;
  final VoidCallback onStartCleared;
  final VoidCallback onEndTap;
  final ValueChanged<SearchPlace> onPlaceTap;
  final ValueChanged<FuelType> onFuelChanged;

  @override
  Widget build(BuildContext context) => Container(
    color: context.colors.surface,
    padding: const EdgeInsets.fromLTRB(8, 4, 20, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.chevron_left),
          label: const Text('Carte'),
          style: TextButton.styleFrom(foregroundColor: context.colors.primary),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                'Sur mon trajet',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 28 * -0.025,
                  color: context.colors.onSurface,
                ),
              ),
              TripPlaceTile(
                icon: Icons.trip_origin,
                label: 'Départ',
                value: start?.name ?? 'Ma position',
                onTap: onStartTap,
                onCleared: start == null ? null : onStartCleared,
              ),
              TripPlaceTile(
                icon: Icons.place,
                label: 'Arrivée',
                value: end?.name ?? 'Choisir une adresse',
                onTap: onEndTap,
              ),
              if (places.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final MapEntry(key: kind, value: place)
                        in places.entries)
                      ActionChip(
                        avatar: Icon(kind.icon, color: context.colors.primary),
                        label: Text('Vers : ${kind.label}'),
                        onPressed: () => onPlaceTap(place),
                      ),
                  ],
                ),
              FuelSelector(selected: fuel, onSelected: onFuelChanged),
            ],
          ),
        ),
      ],
    ),
  );
}
