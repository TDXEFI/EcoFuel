/// Distance et durée d'un trajet en voiture.
class RouteResult {
  const RouteResult({
    required this.distanceInKm,
    required this.durationInMinutes,
  });

  /// Par la route, donc plus que la distance à vol d'oiseau de la liste.
  final double distanceInKm;

  /// Sans les embouteillages.
  final double durationInMinutes;
}
