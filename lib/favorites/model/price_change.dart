import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/formatter/price_text.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';

/// Un prix qui a bougé d'au moins un centime dans une station favorite.
class PriceChange {
  const PriceChange({
    required this.station,
    required this.fuel,
    required this.price,
    required this.thousandths,
  });

  final GasStation station;
  final FuelType fuel;
  final double price;

  /// Écart en millièmes d'euro, négatif pour une baisse.
  final int thousandths;

  bool get isDrop => thousandths < 0;

  /// « 3 centimes de moins ».
  String get difference =>
      '${PriceText.cents(thousandths)} de ${isDrop ? 'moins' : 'plus'}';

  /// « gazole à 1,689 €, 3 centimes de moins ». Les autres carburants sont des
  /// sigles, qui gardent leurs majuscules.
  String get sentence {
    final String name = fuel == FuelType.diesel
        ? fuel.label.toLowerCase()
        : fuel.label;

    return '$name à ${PriceText.euros(price)}, $difference';
  }
}
