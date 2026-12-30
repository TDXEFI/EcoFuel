/// La voiture de l'utilisateur, d'après laquelle un plein et un trajet sont
/// chiffrés. Chaque valeur reste `null` tant qu'elle n'est pas renseignée.
class Car {
  const Car({this.tankInLitres, this.consumptionPerHundredKm});

  /// Réservoir retenu à défaut : celui d'une compacte courante.
  static const int averageTankInLitres = 50;

  static const List<int> tankChoices = [30, 35, 40, 45, 50, 55, 60, 70, 80];
  static const List<int> consumptionChoices = [4, 5, 6, 7, 8, 9, 10, 12];

  final int? tankInLitres;
  final int? consumptionPerHundredKm;

  int get tank => tankInLitres ?? averageTankInLitres;

  double fullTankCost(double pricePerLitre) => tank * pricePerLitre;

  /// Carburant de l'aller-retour, en euros ; `null` sans consommation connue.
  double? roundTripCost({
    required double pricePerLitre,
    required double distanceInKm,
  }) => switch (consumptionPerHundredKm) {
    null => null,
    final int consumption =>
      2 * distanceInKm * consumption / 100 * pricePerLitre,
  };
}
