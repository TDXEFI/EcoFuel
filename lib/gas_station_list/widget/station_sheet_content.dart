import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/gas_station_group.dart';
import 'package:ecofuel/gas_station_list/model/price_filter.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card_list.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/gas_station_list/widget/message_state.dart';
import 'package:flutter/material.dart';

/// Contenu de la feuille des stations : indicateur de chargement, état vide,
/// ou les cartes des stations.
///
/// Sliver, posé sous la poignée de la feuille. [peekKey] désigne dans chaque
/// cas ce que la feuille repliée doit laisser voir.
class StationSheetContent extends StatelessWidget {
  const StationSheetContent({
    super.key,
    required this.isLoading,
    required this.groups,
    required this.fuel,
    required this.radius,
    required this.peekKey,
    required this.onRetry,
    required this.onStationTap,
    this.updatedAt,
    this.favoriteIds = const {},
    this.onFavoriteTap,
    this.secondFuel,
    this.car = const Car(),
    this.maxPriceInCents,
  });

  static const double _loadingHeight = 120;

  final bool isLoading;
  final List<GasStationGroup> groups;
  final FuelType fuel;
  final FuelType? secondFuel;
  final Car car;

  /// Prix maximum choisi, rappelé quand il ne laisse aucune station.
  final int? maxPriceInCents;
  final SearchRadius radius;
  final Key peekKey;
  final VoidCallback onRetry;
  final GasStationTapCallback onStationTap;
  final DateTime? updatedAt;
  final Set<String> favoriteIds;
  final ValueChanged<GasStation>? onFavoriteTap;

  String get _priceText => switch (maxPriceInCents) {
    null => '',
    final int cents => 'sous ${PriceFilter.format(cents)} ',
  };

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SliverToBoxAdapter(
        child: SizedBox(
          key: peekKey,
          height: _loadingHeight,
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (groups.isEmpty) {
      return SliverToBoxAdapter(
        child: KeyedSubtree(
          key: peekKey,
          child: MessageState(
            icon: Icons.local_gas_station_outlined,
            message:
                'Aucune station proposant du ${fuel.label} '
                '$_priceText'
                'à moins de ${radius.label}.',
            onRetry: onRetry,
          ),
        ),
      );
    }

    return GasStationCardList(
      groups: groups,
      fuel: fuel,
      secondFuel: secondFuel,
      car: car,
      peekKey: peekKey,
      updatedAt: updatedAt,
      onStationTap: onStationTap,
      favoriteIds: favoriteIds,
      onFavoriteTap: onFavoriteTap,
    );
  }
}
