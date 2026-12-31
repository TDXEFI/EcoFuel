import 'package:ecofuel/favorites/model/price_change.dart';
import 'package:ecofuel/favorites/model/seen_price.dart';
import 'package:ecofuel/favorites/service/seen_prices_store.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:flutter/foundation.dart';

/// Compare le prix des stations favorites avec le dernier vu sur l'appareil.
///
/// Rien ne tourne appli fermée : la comparaison se fait à l'ouverture et au
/// retour au premier plan.
class PriceAlerts extends ChangeNotifier {
  PriceAlerts(this._store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final SeenPricesStore _store;
  final DateTime Function() _clock;

  final Map<_Key, SeenPrice> _seen = {};
  final Map<String, GasStation> _stations = {};

  bool _isDisposed = false;

  /// Lu une seule fois. Illisible, tout redevient un premier passage : aucune
  /// alerte plutôt qu'une fausse.
  late final Future<void> _loaded = _load();

  Future<void> _load() async {
    try {
      final Map<String, SeenPrice> stored = await _store.load();

      for (final MapEntry(:key, :value) in stored.entries) {
        if (_keyOf(key) case final _Key known) {
          _seen[known] = value;
        }
      }
    } catch (error) {
      debugPrint('Prix vus illisibles : $error');
    }
  }

  /// Tous les changements à montrer, la plus forte baisse d'abord.
  List<PriceChange> get changes => [
    for (final MapEntry(:key, :value) in _seen.entries)
      ?_changeOf(key, value.changeAt(_clock())),
  ]..sort((a, b) => a.thousandths.compareTo(b.thousandths));

  /// Les baisses du bandeau, tant qu'il n'a pas été refermé.
  List<PriceChange> get bannerDrops => [
    for (final change in changes)
      if (change.isDrop && !_seen[_keyFor(change)]!.isBannerClosed) change,
  ];

  /// Stations en baisse que la personne n'a pas encore vues dans ses favoris.
  int get unreadDropCount => {
    for (final change in changes)
      if (change.isDrop && !_seen[_keyFor(change)]!.isRead) change.station.id,
  }.length;

  PriceChange? changeFor(String stationId, FuelType fuel) {
    final _Key key = (stationId: stationId, fuel: fuel);
    final SeenPrice? seen = _seen[key];

    return seen == null ? null : _changeOf(key, seen.changeAt(_clock()));
  }

  PriceChange? _changeOf(_Key key, int thousandths) {
    final GasStation? station = _stations[key.stationId];

    return station == null || thousandths == 0
        ? null
        : PriceChange(
            station: station,
            fuel: key.fuel,
            price: _seen[key]!.price,
            thousandths: thousandths,
          );
  }

  /// Compare les prix reçus de [stations] pour les carburants choisis.
  ///
  /// Un favori retiré ou un carburant abandonné s'oublient : les reprendre
  /// plus tard ne doit pas annoncer un écart vieux de plusieurs mois.
  Future<void> observe(
    Iterable<GasStation> stations, {
    required Set<FuelType> fuels,
    required Set<String> favoriteIds,
  }) async {
    await _loaded;

    _seen.removeWhere(
      (key, _) =>
          !favoriteIds.contains(key.stationId) || !fuels.contains(key.fuel),
    );

    for (final station in stations) {
      if (favoriteIds.contains(station.id)) {
        _stations[station.id] = station;
        _compare(station, fuels);
      }
    }

    await _publish();
  }

  void _compare(GasStation station, Set<FuelType> fuels) {
    for (final fuel in fuels) {
      final _Key key = (stationId: station.id, fuel: fuel);

      if ((station.priceFor(fuel), station.priceUpdatedAtFor(fuel)) case (
        final double price,
        final DateTime updatedAt,
      )) {
        _seen[key] =
            _seen[key]?.next(
              price: price,
              updatedAt: updatedAt,
              isOld: station.hasOldPrice(fuel),
            ) ??
            SeenPrice.first(price: price, updatedAt: updatedAt);
      }
    }
  }

  /// Une station qu'on vient d'ajouter part du prix affiché à cet instant.
  Future<void> startFrom(GasStation station, Set<FuelType> fuels) async {
    await _loaded;

    _seen.removeWhere((key, _) => key.stationId == station.id);
    _stations[station.id] = station;
    _compare(station, fuels);

    await _publish();
  }

  Future<void> closeBanner() => _updateAll((seen) => seen.withBannerClosed());

  /// Les favoris viennent d'être montrés avec leurs changements.
  Future<void> markRead() {
    final DateTime now = _clock();

    return _updateAll((seen) => seen.markedRead(now));
  }

  Future<void> _updateAll(SeenPrice Function(SeenPrice seen) update) async {
    await _loaded;

    _seen.updateAll((_, seen) => seen.change == 0 ? seen : update(seen));

    await _publish();
  }

  Future<void> _publish() async {
    if (!_isDisposed) {
      notifyListeners();
    }

    try {
      await _store.save({
        for (final MapEntry(:key, :value) in _seen.entries)
          '${key.stationId}/${key.fuel.name}': value,
      });
    } catch (error) {
      debugPrint('Prix vus non enregistrés : $error');
    }
  }

  static _Key _keyFor(PriceChange change) =>
      (stationId: change.station.id, fuel: change.fuel);

  static _Key? _keyOf(String stored) {
    final int separator = stored.lastIndexOf('/');
    final FuelType? fuel = FuelType.values
        .asNameMap()[stored.substring(separator + 1)];

    return separator < 0 || fuel == null
        ? null
        : (stationId: stored.substring(0, separator), fuel: fuel);
  }

  @override
  void dispose() {
    _isDisposed = true;

    super.dispose();
  }
}

typedef _Key = ({String stationId, FuelType fuel});
