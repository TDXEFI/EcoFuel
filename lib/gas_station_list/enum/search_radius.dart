/// Rayon de recherche autour du centre, à vol d'oiseau.
enum SearchRadius {
  fiveKm(5, mapStationLimit: 10),
  tenKm(10, mapStationLimit: 10),
  twentyFiveKm(25, mapStationLimit: 20),
  fiftyKm(50, mapStationLimit: 30);

  const SearchRadius(this.inKm, {required this.mapStationLimit});

  final int inKm;

  /// Nombre de stations placées sur la carte : un rayon plus grand couvre plus
  /// de communes et mérite plus de marqueurs, mais au-delà la carte devient
  /// illisible.
  final int mapStationLimit;

  String get label => '$inKm km';
}
