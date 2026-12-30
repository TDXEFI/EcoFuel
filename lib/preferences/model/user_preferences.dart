import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/preferences/model/car.dart';

/// Ce que l'utilisateur veut retrouver à chaque ouverture.
class UserPreferences {
  const UserPreferences({
    required this.fuel,
    required this.radius,
    this.secondFuel,
    this.places = const {},
    this.car = const Car(),
  });

  /// Carburant préféré : les stations sont classées à son prix.
  final FuelType fuel;

  /// Second carburant possible, dont le prix s'affiche à côté.
  final FuelType? secondFuel;

  final SearchRadius radius;

  /// Maison et travail, s'ils ont été renseignés.
  final Map<SavedPlace, SearchPlace> places;

  final Car car;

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
