import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/gas_station_list/widget/map/gas_station_map.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// La carte, en fond sous l'en-tête et la feuille des stations.
class GasStationMapBackground extends StatelessWidget {
  const GasStationMapBackground({
    super.key,
    required this.stations,
    required this.fuel,
    required this.radius,
    required this.coveredInsets,
    required this.framingInsets,
    this.userCoordinates,
    this.locate,
    this.livePosition,
    this.searchCenter,
    this.onFavoritesTap,
    this.favoriteDropCount = 0,
    this.onPreferencesTap,
    this.onTripTap,
    this.car = const Car(),
    this.checkedAt,
  });

  final List<GasStation> stations;
  final FuelType fuel;
  final SearchRadius radius;
  final ValueListenable<EdgeInsets> coveredInsets;
  final EdgeInsets framingInsets;
  final UserCoordinates? userCoordinates;

  /// Position suivie en direct ; à défaut, celle du dernier chargement.
  final ValueListenable<UserCoordinates?>? livePosition;

  /// Redemande la position à l'ouverture d'une fiche.
  final Future<UserCoordinates> Function()? locate;
  final UserCoordinates? searchCenter;
  final VoidCallback? onFavoritesTap;
  final int favoriteDropCount;
  final VoidCallback? onPreferencesTap;
  final VoidCallback? onTripTap;
  final Car car;
  final DateTime? checkedAt;

  @override
  Widget build(BuildContext context) {
    final UserCoordinates? coordinates = userCoordinates ?? searchCenter;

    // Position introuvable : le lieu cherché en tient lieu.
    //
    // Seul le premier chargement n'a pas encore de position : un échec
    // remplace tout l'écran par son message, et les suivants gardent la
    // dernière position connue.
    if (coordinates == null) {
      return ColoredBox(color: context.colors.surfaceMuted);
    }

    return GasStationMap(
      stations: stations,
      fuel: fuel,
      userCoordinates: coordinates,
      lastPosition: userCoordinates,
      locate: locate,
      livePosition: livePosition,
      searchCenter: searchCenter,
      radius: radius,
      coveredInsets: coveredInsets,
      framingInsets: framingInsets,
      onFavoritesTap: onFavoritesTap,
      favoriteDropCount: favoriteDropCount,
      onPreferencesTap: onPreferencesTap,
      onTripTap: onTripTap,
      car: car,
      checkedAt: checkedAt,
    );
  }
}
