/// Heure de Paris, celle des relevés de l'État.
abstract final class ParisTime {
  /// L'API écrit « +00:00 » derrière une heure de Paris : lue telle quelle,
  /// elle rajeunirait chaque prix d'une heure l'hiver et de deux l'été.
  static DateTime? parse(String? text) {
    final DateTime? read = DateTime.tryParse(text ?? '')?.toUtc();

    if (read == null) {
      return null;
    }

    final bool isSummer =
        !read.isBefore(_lastSunday(read.year, DateTime.march, hour: 2)) &&
        read.isBefore(_lastSunday(read.year, DateTime.october, hour: 3));

    return read.subtract(Duration(hours: isSummer ? 2 : 1));
  }

  /// Mars et octobre ont 31 jours.
  static DateTime _lastSunday(int year, int month, {required int hour}) {
    final lastDay = DateTime.utc(year, month, 31, hour);

    return lastDay.subtract(Duration(days: lastDay.weekday % 7));
  }
}
