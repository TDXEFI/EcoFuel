import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre l'itinéraire vers une station dans Google Maps.
///
/// Google Maps guide déjà mieux qu'une route tracée dans l'application :
/// trafic, guidage vocal, recalcul en route. Le lien universel ouvre l'app
/// Google Maps quand elle est installée, le site sinon.
class DirectionsLauncher {
  const DirectionsLauncher();

  /// Sans [start], Google Maps choisit lui-même le départ, parfois mal. Le
  /// lui donner demande `navigate`, sans quoi il montre un simple aperçu.
  static Uri uriFor(GasStation station, {UserCoordinates? start}) =>
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        if (start != null) 'origin': '${start.latitude},${start.longitude}',
        'destination': '${station.latitude},${station.longitude}',
        'travelmode': 'driving',
        if (start != null) 'dir_action': 'navigate',
      });

  /// `false` quand aucune application n'a pu ouvrir le lien.
  Future<bool> open(GasStation station, {UserCoordinates? start}) => launchUrl(
    uriFor(station, start: start),
    mode: LaunchMode.externalApplication,
  );
}
