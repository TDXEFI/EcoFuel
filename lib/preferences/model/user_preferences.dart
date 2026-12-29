import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/travel_time.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';

/// Ce que l'utilisateur veut retrouver à chaque ouverture.
class UserPreferences {
  const UserPreferences({
    required this.fuel,
    required this.travelTime,
    this.secondFuel,
    this.places = const {},
  });

  /// Carburant préféré : les stations sont classées à son prix.
  final FuelType fuel;

  /// Second carburant possible, dont le prix s'affiche à côté.
  final FuelType? secondFuel;

  final TravelTime travelTime;

  /// Maison et travail, s'ils ont été renseignés.
  final Map<SavedPlace, SearchPlace> places;

  /// L'adresse gardée qui correspond à [place], s'il y en a une.
  SavedPlace? savedPlaceAt(SearchPlace? place) => place == null
      ? null
      : SavedPlace.values
            .where((kind) => places[kind]?.isSamePointAs(place) ?? false)
            .firstOrNull;

  /// Le carburant à montrer à côté de [selected] ; `null` si l'utilisateur
  /// n'en a choisi qu'un ou regarde un tout autre carburant.
  FuelType? companionOf(FuelType selected) {
    if (selected == fuel) {
      return secondFuel;
    }

    return selected == secondFuel ? fuel : null;
  }
}
