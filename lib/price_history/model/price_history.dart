/// Un prix déclaré par une station.
class PricePoint {
  const PricePoint({
    required this.price,
    required this.since,
    required this.seenUntil,
  });

  final double price;

  /// Date déclarée par la station.
  final DateTime since;

  /// Dernière fois où l'application a constaté ce prix.
  final DateTime seenUntil;
}

/// Les prix connus d'un carburant dans une station, du plus ancien au dernier.
class PriceHistory {
  const PriceHistory([this.points = const []]);

  /// Un peu plus que les six mois affichés.
  static const Duration _keptFor = Duration(days: 190);

  /// Constater le même prix toutes les minutes n'apprend rien de plus.
  static const Duration _worthNoting = Duration(hours: 1);

  /// En deçà, un prix qui n'a pas bougé n'est pas encore une information.
  static const Duration _worthShowing = Duration(days: 7);

  final List<PricePoint> points;

  /// Faux tant que la courbe ne serait qu'un trait plat de quelques jours :
  /// beaucoup de stations redéclarent chaque matin le même prix.
  bool get isWorthShowing =>
      points.length > 1 &&
      (points.any((point) => point.price != points.first.price) ||
          points.last.seenUntil.difference(points.first.since) >=
              _worthShowing);

  /// Faux si [point] n'apprend rien qui vaille une écriture.
  bool learnsFrom(PricePoint point) => !points.any(
    (known) =>
        known.since == point.since &&
        known.price == point.price &&
        point.seenUntil.difference(known.seenUntil) < _worthNoting,
  );

  /// Une même date remplace le prix connu : la station l'a corrigé, ou il
  /// vient d'être constaté à nouveau.
  PriceHistory adding(PricePoint point) {
    DateTime seenUntil = point.seenUntil.isBefore(point.since)
        ? point.since
        : point.seenUntil;

    for (final known in points) {
      if (known.since == point.since && known.seenUntil.isAfter(seenUntil)) {
        seenUntil = known.seenUntil;
      }
    }

    final List<PricePoint> merged = [
      for (final known in points)
        if (known.since != point.since) known,
      PricePoint(price: point.price, since: point.since, seenUntil: seenUntil),
    ]..sort((a, b) => a.since.compareTo(b.since));

    final DateTime oldest = merged.last.seenUntil.subtract(_keptFor);

    return PriceHistory([
      for (final (index, known) in merged.indexed)
        if (index == merged.length - 1 ||
            merged[index + 1].since.isAfter(oldest))
          known,
    ]);
  }
}
