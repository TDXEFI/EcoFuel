import 'dart:convert';

import 'package:ecofuel/favorites/model/seen_price.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Où les derniers prix vus sont gardés d'un lancement à l'autre.
abstract interface class SeenPricesStore {
  Future<Map<String, SeenPrice>> load();

  Future<void> save(Map<String, SeenPrice> prices);
}

/// Clés des préférences de l'application. Renommer une valeur renomme la clé
/// stockée.
enum _PreferenceKey { favoriteSeenPrices }

/// Garde les prix vus sur l'appareil : rien n'est envoyé.
class DeviceSeenPricesStore implements SeenPricesStore {
  const DeviceSeenPricesStore();

  @override
  Future<Map<String, SeenPrice>> load() async {
    final String? stored = await SharedPreferencesAsync().getString(
      _PreferenceKey.favoriteSeenPrices.name,
    );

    if (stored == null) {
      return const {};
    }

    final prices = jsonDecode(stored) as Map<String, dynamic>;

    return {
      for (final MapEntry(:key, :value) in prices.entries)
        key: SeenPrice.fromJson(value as Map<String, dynamic>),
    };
  }

  @override
  Future<void> save(Map<String, SeenPrice> prices) => SharedPreferencesAsync()
      .setString(_PreferenceKey.favoriteSeenPrices.name, jsonEncode(prices));
}
