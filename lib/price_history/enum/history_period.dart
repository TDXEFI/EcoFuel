/// Durées que la courbe des prix sait montrer.
enum HistoryPeriod {
  month('30 jours', Duration(days: 30)),
  halfYear('6 mois', Duration(days: 182));

  const HistoryPeriod(this.label, this.length);

  final String label;
  final Duration length;
}
