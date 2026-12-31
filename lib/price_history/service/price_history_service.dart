import 'dart:convert';

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/paris_time.dart';
import 'package:ecofuel/price_history/model/price_history.dart';
import 'package:ecofuel/price_history/service/price_history_store.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Les prix connus d'une station, et si l'État a pu être interrogé.
typedef OpenedHistory = ({StationPrices prices, bool isOnline});

/// Construit l'historique des prix sur l'appareil.
///
/// L'État ne publie par station que le prix du moment, et dans un second jeu
/// de données celui de la veille ; ses archives sont des fichiers nationaux de
/// plusieurs dizaines de mégaoctets, trop lourds pour un téléphone.
class PriceHistoryService {
  const PriceHistoryService([this._store = const DevicePriceHistoryStore()]);

  final PriceHistoryStore _store;

  static const String _yesterdayUrl =
      'https://data.economie.gouv.fr/api/explore/v2.1/'
      'catalog/datasets/prix-carburants-quotidien/records';

  static const Duration _patience = Duration(seconds: 6);

  /// De quoi couvrir les favoris et les stations consultées sans remplir la
  /// mémoire de l'appareil.
  static const int _maxStations = 40;

  /// Note les prix de [stations] déjà suivies, et commence à suivre celles de
  /// [follow]. Un échec se tait : la courbe est un confort.
  Future<void> record(
    Iterable<GasStation> stations, {
    Set<String> follow = const {},
    DateTime? now,
  }) async {
    try {
      final Set<String> known = await _store.stationIds();

      for (final station in stations) {
        if (known.contains(station.id) || follow.contains(station.id)) {
          await _note(station, now ?? DateTime.now());
        }
      }
    } catch (error) {
      debugPrint('Prix non notés : $error');
    }
  }

  Future<void> _note(GasStation station, DateTime now) async {
    final StationPrices known = await _store.load(station.id);
    final StationPrices updated = _merge(known, _pricesOf(station, now));

    if (!identical(known, updated)) {
      await _store.save(station.id, updated);
    }
  }

  /// Ouvre la courbe d'une station, qui sera désormais suivie.
  Future<OpenedHistory> open(GasStation station, {DateTime? now}) async {
    final DateTime readAt = now ?? DateTime.now();
    final StationPrices known = await _loadOrEmpty(station.id);
    final StationPrices current = _merge(known, _pricesOf(station, readAt));
    final List<(FuelType, PricePoint)>? yesterday = await _fetchYesterday(
      station.id,
      readAt,
    );
    final StationPrices updated = _merge(current, yesterday ?? const []);

    if (!identical(known, updated)) {
      await _saveQuietly(station.id, updated);
    }

    return (prices: updated, isOnline: yesterday != null);
  }

  Future<StationPrices> _loadOrEmpty(String stationId) async {
    try {
      return await _store.load(stationId);
    } catch (error) {
      debugPrint('Historique illisible : $error');

      return const {};
    }
  }

  Future<void> _saveQuietly(String stationId, StationPrices prices) async {
    try {
      await _makeRoomFor(stationId);
      await _store.save(stationId, prices);
    } catch (error) {
      debugPrint('Historique non enregistré : $error');
    }
  }

  /// Au-delà de la limite, la station vue il y a le plus longtemps s'en va.
  Future<void> _makeRoomFor(String stationId) async {
    final Set<String> known = await _store.stationIds();

    if (known.contains(stationId) || known.length < _maxStations) {
      return;
    }

    final Map<String, DateTime> seenAt = {
      for (final id in known) id: _lastSeen(await _store.load(id)),
    };
    final List<String> oldestFirst = known.toList()
      ..sort((a, b) => seenAt[a]!.compareTo(seenAt[b]!));

    for (final id in oldestFirst.take(known.length - _maxStations + 1)) {
      await _store.remove(id);
    }
  }

  static DateTime _lastSeen(StationPrices prices) => prices.values
      .expand((history) => history.points)
      .map((point) => point.seenUntil)
      .fold(
        DateTime.utc(1970),
        (latest, seen) => seen.isAfter(latest) ? seen : latest,
      );

  /// Rend [known] lui-même quand aucun point n'apprend rien.
  static StationPrices _merge(
    StationPrices known,
    Iterable<(FuelType, PricePoint)> points,
  ) {
    StationPrices merged = known;

    for (final (fuel, point) in points) {
      final PriceHistory history = merged[fuel] ?? const PriceHistory();

      if (history.learnsFrom(point)) {
        merged = {...merged, fuel: history.adding(point)};
      }
    }

    return merged;
  }

  static List<(FuelType, PricePoint)> _pricesOf(
    GasStation station,
    DateTime now,
  ) => [
    for (final fuel in FuelType.values)
      if ((station.priceFor(fuel), station.priceUpdatedAtFor(fuel)) case (
        final double price,
        final DateTime since,
      ))
        (
          fuel,
          PricePoint(
            price: price,
            since: since.toUtc(),
            seenUntil: now.toUtc(),
          ),
        ),
  ];

  /// Les prix de la veille : la courbe a deux marches dès la première visite
  /// si la station a changé son prix depuis. `null` si l'État ne répond pas.
  static Future<List<(FuelType, PricePoint)>?> _fetchYesterday(
    String stationId,
    DateTime now,
  ) async {
    // Un identifiant de l'État est numérique : ne rien laisser passer d'autre.
    if (!RegExp(r'^\d+$').hasMatch(stationId)) {
      return const [];
    }

    try {
      final http.Response response = await http
          .get(
            Uri.parse(_yesterdayUrl).replace(
              queryParameters: {
                'where': 'id="$stationId"',
                // Une station y a plusieurs lignes identiques par carburant.
                'group_by': 'prix_nom,prix_maj,prix_valeur',
                'limit': '20',
              },
            ),
          )
          .timeout(_patience);

      if (response.statusCode != 200) {
        return null;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final DateTime today = now.toLocal();
      final DateTime midnight = DateTime(
        today.year,
        today.month,
        today.day,
      ).toUtc();

      return [
        for (final row in body['results'] as List<dynamic>? ?? const [])
          ?_yesterdayPoint(row as Map<String, dynamic>, midnight),
      ];
    } catch (error) {
      debugPrint('Prix de la veille indisponibles : $error');

      return null;
    }
  }

  static (FuelType, PricePoint)? _yesterdayPoint(
    Map<String, dynamic> row,
    DateTime midnight,
  ) {
    final FuelType? fuel = FuelType.values
        .where((fuel) => fuel.label == row['prix_nom'])
        .firstOrNull;
    final DateTime? since = ParisTime.parse(row['prix_maj']?.toString());
    final Object? price = row['prix_valeur'];

    return fuel == null || since == null || price is! num
        ? null
        : (
            fuel,
            PricePoint(
              price: price.toDouble(),
              since: since,
              seenUntil: midnight,
            ),
          );
  }
}
