import 'dart:math' as math;

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';

/// Ce que la moins chère fait gagner sur un plein, face à la plus chère.
abstract final class TankSaving {
  static const int tankInLitres = 50;

  /// En euros entiers, arrondi en dessous. `null` si le gain est inférieur à
  /// un euro, ou si le meilleur prix est trop ancien pour promettre un gain.
  static int? inEuros({
    required GasStation cheapest,
    required Iterable<GasStation> stations,
    required FuelType fuel,
  }) {
    final double? best = cheapest.priceFor(fuel);

    if (best == null || cheapest.hasOldPrice(fuel)) {
      return null;
    }

    final double highest = stations
        .where((station) => !station.hasOldPrice(fuel))
        .map((station) => station.priceFor(fuel))
        .nonNulls
        .fold(best, math.max);

    // En millièmes d'euro : les décimales d'un prix ne se soustraient pas
    // exactement.
    final int euros = ((highest - best) * 1000).round() * tankInLitres ~/ 1000;

    return euros > 0 ? euros : null;
  }
}
