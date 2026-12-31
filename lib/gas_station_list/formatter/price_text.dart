import 'package:intl/intl.dart';

/// Écrit un prix et un écart de prix : « 1,689 € », « 3 centimes ».
abstract final class PriceText {
  static final NumberFormat _price = NumberFormat('0.000', 'fr_FR');
  static final NumberFormat _cents = NumberFormat('0.#', 'fr_FR');

  static String euros(double price) => '${_price.format(price)} €';

  /// Les prix ont trois décimales : les comparer en entiers évite qu'un
  /// centime pile tombe à 0,0099999.
  static int thousandths(double price) => (price * 1000).round();

  /// Une espace insécable : le nombre ne doit pas finir seul une ligne.
  static String cents(int thousandths) {
    final double cents = thousandths.abs() / 10;

    return '${_cents.format(cents)}\u00A0centime${cents >= 2 ? 's' : ''}';
  }
}
