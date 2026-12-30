import 'package:ecofuel/gas_station_list/enum/search_radius.dart';

/// Centralise les niveaux de zoom de la carte, pour qu'elle montre à peu près
/// tout le rayon choisi.
abstract final class MapZoom {
  static double forRadius(SearchRadius radius) => switch (radius) {
    SearchRadius.fiveKm => 12.4,
    SearchRadius.tenKm => 11.4,
    SearchRadius.twentyFiveKm => 10.1,
    SearchRadius.fiftyKm => 9.1,
  };
}
