/// Rayon de recherche autour du centre, à vol d'oiseau.
enum SearchRadius {
  fiveKm(5, mapStationLimit: 10),
  tenKm(10, mapStationLimit: 10),
  twentyKm(20, mapStationLimit: 15),
  thirtyKm(30, mapStationLimit: 20);

  const SearchRadius(this.inKm, {required this.mapStationLimit});

  final int inKm;

  /// Nombre de stations placées sur la carte : un rayon plus grand couvre plus
  /// de communes et mérite plus de marqueurs, mais au-delà la carte devient
  /// illisible.
  final int mapStationLimit;

  String get label => '$inKm km';
}
