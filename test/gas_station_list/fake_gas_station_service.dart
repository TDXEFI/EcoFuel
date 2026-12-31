import 'package:ecofuel/favorites/model/seen_price.dart';
import 'package:ecofuel/favorites/service/favorite_stations_store.dart';
import 'package:ecofuel/favorites/service/seen_prices_store.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/missing_position_cause.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/preferences/model/user_preferences.dart';
import 'package:ecofuel/preferences/service/user_preferences_store.dart';
import 'package:ecofuel/gas_station_list/gas_station_list_page.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/gas_station_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/price_history/service/price_history_service.dart';
import 'package:ecofuel/price_history/service/price_history_store.dart';
import 'package:ecofuel/trip/model/trip_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpGasStationListPage(
  WidgetTester tester,
  GasStationService service, {
  PlaceSearchService placeSearch = const PlaceSearchService(),
  FavoriteStationsStore? favoritesStore,
  UserPreferencesStore? preferencesStore,
  SeenPricesStore? seenPricesStore,
  PriceHistoryStore? priceHistoryStore,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: GasStationListPage(
        service: service,
        placeSearch: placeSearch,
        favoritesStore: favoritesStore ?? InMemoryFavoriteStationsStore(),
        seenPricesStore: seenPricesStore ?? InMemorySeenPricesStore(),
        priceHistory: PriceHistoryService(
          priceHistoryStore ?? InMemoryPriceHistoryStore(),
        ),
        preferencesStore:
            preferencesStore ??
            InMemoryUserPreferencesStore(
              const UserPreferences(
                fuel: FuelType.e10,
                radius: SearchRadius.tenKm,
              ),
            ),
      ),
    ),
  );
}

/// Réglages gardés en mémoire ; `null` simule la première ouverture.
class InMemoryUserPreferencesStore implements UserPreferencesStore {
  InMemoryUserPreferencesStore(this.saved);

  UserPreferences? saved;

  @override
  Future<UserPreferences?> load() async => saved;

  @override
  Future<void> save(UserPreferences preferences) async => saved = preferences;
}

/// Favoris gardés en mémoire : les préférences de l'appareil n'existent pas
/// en test.
class InMemoryFavoriteStationsStore implements FavoriteStationsStore {
  InMemoryFavoriteStationsStore([Set<String>? ids]) : ids = {...?ids};

  Set<String> ids;

  @override
  Future<Set<String>> load() async => {...ids};

  @override
  Future<void> save(Set<String> stationIds) async => ids = {...stationIds};
}

/// Prix vus gardés en mémoire.
class InMemorySeenPricesStore implements SeenPricesStore {
  Map<String, SeenPrice> prices = {};

  @override
  Future<Map<String, SeenPrice>> load() async => {...prices};

  @override
  Future<void> save(Map<String, SeenPrice> prices) async =>
      this.prices = {...prices};
}

/// Historique gardé en mémoire, sous la forme écrite sur l'appareil.
class InMemoryPriceHistoryStore implements PriceHistoryStore {
  final Map<String, String> stored = {};

  int saveCount = 0;

  @override
  Future<Set<String>> stationIds() async => stored.keys.toSet();

  @override
  Future<StationPrices> load(String stationId) async =>
      switch (stored[stationId]) {
        null => const {},
        final String json => DevicePriceHistoryStore.decode(json),
      };

  @override
  Future<void> save(String stationId, StationPrices prices) async {
    saveCount++;
    stored[stationId] = DevicePriceHistoryStore.encode(prices);
  }

  @override
  Future<void> remove(String stationId) async => stored.remove(stationId);
}

/// La page s'ouvre sur la carte : la liste complète se déploie d'un tap sur
/// la poignée de la feuille.
Future<void> expandStationList(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Afficher la liste'));
  await tester.pumpAndSettle();
}

/// Faux GasStationService utilisé uniquement pendant les tests.
///
/// Aucun GPS réel et aucun appel Internet n'est effectué.
class FakeGasStationService implements GasStationService {
  @override
  Stream<UserCoordinates> watchCoordinates() => const Stream.empty();

  FakeGasStationService({this.stations = const [], this.error});

  List<GasStation> stations;

  Object? error;

  /// Nombre de fois où les stations
  /// ont été demandées.
  int callCount = 0;

  /// Dernier rayon reçu.
  SearchRadius? lastRadius;

  /// Dernier centre de recherche reçu.
  UserCoordinates? lastCoordinates;

  bool positionGranted = true;

  @override
  Future<bool> isPositionGranted() async => positionGranted;

  @override
  Future<bool> openPositionSettings(MissingPositionCause cause) async => false;

  /// Simule la position GPS de l'utilisateur.
  @override
  Future<UserCoordinates> currentCoordinates() async {
    if (error != null) {
      throw error!;
    }

    return const UserCoordinates(latitude: 47.2184, longitude: -1.5536);
  }

  /// Stations demandées par identifiant, cherchées parmi [stations].
  @override
  Future<List<GasStation>> fetchStationsByIds(
    Set<String> ids, {
    required UserCoordinates from,
  }) async => stations.where((station) => ids.contains(station.id)).toList();

  @override
  Future<List<GasStation>> fetchPricesOf(Set<String> ids) async =>
      stations.where((station) => ids.contains(station.id)).toList();

  @override
  Future<List<GasStation>> fetchStationsAlong(TripRoute route) async =>
      stations;

  /// Simule la récupération des stations.
  @override
  Future<List<GasStation>> fetchNearbyStations({
    required SearchRadius radius,
    UserCoordinates? coordinates,
  }) async {
    callCount++;

    lastRadius = radius;

    lastCoordinates = coordinates;

    if (error != null) {
      throw error!;
    }

    return stations;
  }
}
