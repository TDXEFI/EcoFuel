import 'dart:convert';

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/price_history/model/price_history.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef StationPrices = Map<FuelType, PriceHistory>;

/// Où les prix vus sont gardés, station par station.
abstract interface class PriceHistoryStore {
  Future<Set<String>> stationIds();

  /// Vide si la station n'a jamais été vue.
  Future<StationPrices> load(String stationId);

  Future<void> save(String stationId, StationPrices prices);

  Future<void> remove(String stationId);
}

/// Garde les prix vus sur l'appareil : rien n'est envoyé.
///
/// Une clé par station, et des nombres entiers : six mois de prix d'une
/// station tiennent en quelques kilo-octets.
class DevicePriceHistoryStore implements PriceHistoryStore {
  const DevicePriceHistoryStore();

  /// Renommer ce préfixe perdrait les courbes déjà commencées.
  static const String _prefix = 'priceHistory.';

  SharedPreferencesAsync get _preferences => SharedPreferencesAsync();

  @override
  Future<Set<String>> stationIds() async => {
    for (final key in await _preferences.getKeys())
      if (key.startsWith(_prefix)) key.substring(_prefix.length),
  };

  @override
  Future<StationPrices> load(String stationId) async {
    final String? stored = await _preferences.getString('$_prefix$stationId');

    return stored == null ? const {} : decode(stored);
  }

  @override
  Future<void> save(String stationId, StationPrices prices) =>
      _preferences.setString('$_prefix$stationId', encode(prices));

  @override
  Future<void> remove(String stationId) =>
      _preferences.remove('$_prefix$stationId');

  static String encode(StationPrices prices) => jsonEncode({
    for (final MapEntry(key: fuel, value: history) in prices.entries)
      fuel.name: [
        for (final point in history.points)
          [
            (point.price * 1000).round(),
            _toSeconds(point.since),
            _toSeconds(point.seenUntil),
          ],
      ],
  });

  static StationPrices decode(String stored) {
    final json = jsonDecode(stored) as Map<String, dynamic>;

    return {
      for (final fuel in FuelType.values)
        if (json[fuel.name] case final List<dynamic> points)
          fuel: PriceHistory([
            for (final point in points.cast<List<dynamic>>())
              PricePoint(
                price: (point[0] as num) / 1000,
                since: _fromSeconds(point[1] as num),
                seenUntil: _fromSeconds(point[2] as num),
              ),
          ]),
    };
  }

  static int _toSeconds(DateTime instant) =>
      instant.millisecondsSinceEpoch ~/ 1000;

  static DateTime _fromSeconds(num seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds.toInt() * 1000, isUtc: true);
}
