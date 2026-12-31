/// Écrit un jour en français, à l'heure de l'appareil.
abstract final class DayText {
  static const List<String> _months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  static const List<String> _spokenMonths = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  /// « 23 déc. »
  static String format(DateTime instant) => _write(instant, _months);

  /// « 23 décembre », pour un lecteur d'écran.
  static String spoken(DateTime instant) => _write(instant, _spokenMonths);

  static String _write(DateTime instant, List<String> months) {
    final DateTime day = instant.toLocal();
    final String number = day.day == 1 ? '1er' : '${day.day}';

    return '$number ${months[day.month - 1]}';
  }
}
