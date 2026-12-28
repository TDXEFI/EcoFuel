import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:flutter/foundation.dart';

/// Un prix à ne pas atteindre, en centimes, et le nombre de stations dessous.
typedef PriceLimit = ({int cents, int count});

/// Choix du prix maximum tel que les en-têtes le montrent.
class PriceFilterChoice {
  const PriceFilterChoice({
    required this.limits,
    required this.total,
    required this.onChanged,
    this.selected,
  });

  final List<PriceLimit> limits;

  /// Nombre de stations sans filtre de prix.
  final int total;

  /// En centimes ; `null` : tous les prix.
  final int? selected;
  final ValueChanged<int?> onChanged;
}

/// Filtre des stations sous un prix, pour le carburant choisi.
///
/// Les paliers suivent les prix de la zone : 2 € n'a aucun sens pour de l'E85.
/// Tout se compte en entiers, un prix comme 1,949 ne tombant pas juste.
abstract final class PriceFilter {
  static const String allPrices = 'Tous les prix';

  static const int _narrowStep = 5;
  static const int _wideStep = 10;

  /// Au-delà de cet écart, des paliers de 5 centimes feraient un menu trop long.
  static const int _wideSpreadInCents = 40;

  /// « 2,00 € »
  static String format(int cents) =>
      '${(cents / 100).toStringAsFixed(2).replaceFirst('.', ',')} €';

  static List<PriceLimit> limitsFor(List<GasStation> stations, FuelType fuel) {
    final List<int> prices = [
      for (final station in stations) ?_tenthsOfCents(station, fuel),
    ]..sort();

    if (prices.isEmpty) {
      return const [];
    }

    final int step = prices.last - prices.first > _wideSpreadInCents * 10
        ? _wideStep
        : _narrowStep;
    final int first = (prices.first ~/ (step * 10) + 1) * step;
    final int last = (prices.last ~/ (step * 10) + 1) * step;

    return [
      for (int cents = first; cents <= last; cents += step)
        (
          cents: cents,
          count: prices.where((price) => price < cents * 10).length,
        ),
    ];
  }

  static List<GasStation> apply(
    List<GasStation> stations, {
    required FuelType fuel,
    required int? limitInCents,
  }) {
    if (limitInCents == null) {
      return stations;
    }

    return stations.where((station) {
      final int? price = _tenthsOfCents(station, fuel);

      return price != null && price < limitInCents * 10;
    }).toList();
  }

  static int? _tenthsOfCents(GasStation station, FuelType fuel) {
    final double? price = station.priceFor(fuel);

    return price == null ? null : (price * 1000).round();
  }
}
