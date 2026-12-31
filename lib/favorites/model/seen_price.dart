import 'package:ecofuel/gas_station_list/formatter/price_text.dart';

/// Le prix d'un carburant dans une station favorite, face au dernier que la
/// personne a vu.
class SeenPrice {
  const SeenPrice({
    required this.reference,
    required this.price,
    required this.updatedAt,
    this.isBannerClosed = false,
    this.readAt,
  });

  /// Première rencontre : rien à comparer.
  const SeenPrice.first({required this.price, required this.updatedAt})
    : reference = price,
      isBannerClosed = false,
      readAt = null;

  factory SeenPrice.fromJson(Map<String, dynamic> json) => SeenPrice(
    reference: (json['reference'] as num).toDouble(),
    price: (json['price'] as num).toDouble(),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    isBannerClosed: json['isBannerClosed'] == true,
    readAt: DateTime.tryParse(json['readAt']?.toString() ?? ''),
  );

  /// Un centime : en deçà, un écart ne se remarque pas.
  static const int threshold = 10;

  /// Un changement lu reste un jour sur la carte de la station.
  static const Duration _shownAfterReading = Duration(days: 1);

  /// Le dernier prix vu par la personne.
  final double reference;

  final double price;

  /// Date déclarée par la station.
  final DateTime updatedAt;

  final bool isBannerClosed;

  /// Quand la personne a vu ce changement dans ses favoris.
  final DateTime? readAt;

  /// En millièmes d'euro, négatif pour une baisse ; 0 sous un centime.
  int get change {
    final int difference =
        PriceText.thousandths(price) - PriceText.thousandths(reference);

    return difference.abs() < threshold ? 0 : difference;
  }

  bool get isRead => readAt != null;

  int changeAt(DateTime now) {
    final DateTime? readAt = this.readAt;

    return readAt != null && now.difference(readAt) > _shownAfterReading
        ? 0
        : change;
  }

  /// Ce qu'il en est après un nouveau relevé.
  ///
  /// Sans nouvelle date, la station n'a rien changé. Un prix ancien n'annonce
  /// rien, et devient la nouvelle référence.
  SeenPrice next({
    required double price,
    required DateTime updatedAt,
    required bool isOld,
  }) {
    if (isOld) {
      return SeenPrice.first(price: price, updatedAt: updatedAt);
    }

    if (!updatedAt.isAfter(this.updatedAt)) {
      return this;
    }

    final int step =
        PriceText.thousandths(price) - PriceText.thousandths(this.price);

    // Une hausse reste discrète : la baisse qui la suit doit s'annoncer même
    // si le prix n'est pas encore revenu à son point de départ.
    final bool fallsAfterRise = change > 0 && step <= -threshold;

    return SeenPrice(
      reference: isRead || isBannerClosed || fallsAfterRise
          ? this.price
          : reference,
      price: price,
      updatedAt: updatedAt,
    );
  }

  SeenPrice withBannerClosed() => _copyWith(isBannerClosed: true);

  SeenPrice markedRead(DateTime now) =>
      _copyWith(isBannerClosed: true, readAt: readAt ?? now);

  SeenPrice _copyWith({required bool isBannerClosed, DateTime? readAt}) =>
      SeenPrice(
        reference: reference,
        price: price,
        updatedAt: updatedAt,
        isBannerClosed: isBannerClosed,
        readAt: readAt ?? this.readAt,
      );

  Map<String, dynamic> toJson() => {
    'reference': reference,
    'price': price,
    'updatedAt': updatedAt.toIso8601String(),
    'isBannerClosed': isBannerClosed,
    'readAt': ?readAt?.toIso8601String(),
  };
}
