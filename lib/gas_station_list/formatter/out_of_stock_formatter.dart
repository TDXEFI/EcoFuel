import 'package:intl/intl.dart';

/// « En rupture depuis le 27/12 », l'année en plus quand ce n'est pas la même.
abstract final class OutOfStockFormatter {
  static String format(DateTime? since, {required DateTime now}) {
    if (since == null) {
      return 'En rupture';
    }

    final DateTime day = since.toLocal();
    final String pattern =
        day.year == now.year || now.difference(day).inDays < 60
        ? 'dd/MM'
        : 'dd/MM/yyyy';

    return 'En rupture depuis le ${DateFormat(pattern).format(day)}';
  }
}
