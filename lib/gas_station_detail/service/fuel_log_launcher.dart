import 'package:ecofuel/gas_station_detail/service/fuel_log_access.dart'
    as access;
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre le carnet de pleins du site, station et prix déjà remplis.
class FuelLogLauncher {
  const FuelLogLauncher();

  bool get isAvailable => access.hasFuelLog();

  /// Tous les prix de la station : le carnet garde celui du carburant de la
  /// voiture, qui n'est pas toujours celui de la recherche. En millièmes
  /// d'euro.
  static Uri uriFor(GasStation station) =>
      Uri.https('liguemanager.fr', '/carnet-de-pleins/noter', {
        'station': '${GasStationCard.titleFor(station)}, ${station.city}',
        for (final fuel in FuelType.values)
          if (station.priceFor(fuel) case final double price)
            _nameOf(fuel): '${(price * 1000).round()}',
      });

  static String _nameOf(FuelType fuel) => switch (fuel) {
    FuelType.diesel => 'gazole',
    FuelType.gplc => 'gpl',
    _ => fuel.name,
  };

  /// `false` quand aucune application n'a pu ouvrir le lien.
  Future<bool> open(GasStation station) =>
      launchUrl(uriFor(station), mode: LaunchMode.externalApplication);
}
