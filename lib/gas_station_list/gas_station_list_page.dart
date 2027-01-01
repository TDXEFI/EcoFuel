import 'dart:async';

import 'package:ecofuel/favorites/favorites_page.dart';
import 'package:ecofuel/favorites/model/favorite_stations.dart';
import 'package:ecofuel/favorites/model/price_alerts.dart';
import 'package:ecofuel/favorites/model/price_change.dart';
import 'package:ecofuel/favorites/service/favorite_stations_store.dart';
import 'package:ecofuel/favorites/service/seen_prices_store.dart';
import 'package:ecofuel/favorites/widget/price_drop_banner.dart';
import 'package:ecofuel/gas_station_detail/gas_station_detail_page.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/gas_station_sort_criterion.dart';
import 'package:ecofuel/gas_station_list/enum/missing_position_cause.dart';
import 'package:ecofuel/gas_station_list/model/brand_filter.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/gas_station_group.dart';
import 'package:ecofuel/gas_station_list/model/live_position.dart';
import 'package:ecofuel/gas_station_list/model/nearby_stations.dart';
import 'package:ecofuel/gas_station_list/model/price_filter.dart';
import 'package:ecofuel/gas_station_list/service/gas_station_service.dart';
import 'package:ecofuel/gas_station_list/service/lifecycle_refresher.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_list_panel.dart';
import 'package:ecofuel/gas_station_list/widget/map/gas_station_map_background.dart';
import 'package:ecofuel/gas_station_list/widget/map/gas_station_map_header.dart';
import 'package:ecofuel/gas_station_list/widget/map/saved_place_bar.dart';
import 'package:ecofuel/gas_station_list/widget/map_list_sheet.dart';
import 'package:ecofuel/gas_station_list/widget/message_state.dart';
import 'package:ecofuel/gas_station_list/widget/missing_position_state.dart';
import 'package:ecofuel/gas_station_list/widget/station_sheet_content.dart';
import 'package:ecofuel/place_search/model/station_search.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/place_search/widget/place_search_sheet.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/preferences/model/saved_preferences.dart';
import 'package:ecofuel/preferences/model/user_preferences.dart';
import 'package:ecofuel/preferences/preferences_page.dart';
import 'package:ecofuel/preferences/service/user_preferences_store.dart';
import 'package:ecofuel/price_history/service/price_history_service.dart';
import 'package:ecofuel/trip/trip_page.dart';
import 'package:flutter/material.dart';

class GasStationListPage extends StatefulWidget {
  const GasStationListPage({
    super.key,
    this.service = const GasStationService(),
    this.placeSearch = const PlaceSearchService(),
    this.favoritesStore,
    this.preferencesStore,
    this.seenPricesStore = const DeviceSeenPricesStore(),
    this.priceHistory = const PriceHistoryService(),
  });

  final GasStationService service;
  final PlaceSearchService placeSearch;

  /// Où garder les favoris ; sans lui, les préférences de l'appareil.
  final FavoriteStationsStore? favoritesStore;

  /// Où garder les réglages ; sans lui, les préférences de l'appareil.
  final UserPreferencesStore? preferencesStore;

  /// Où garder les derniers prix vus dans les favoris.
  final SeenPricesStore seenPricesStore;

  final PriceHistoryService priceHistory;

  @override
  State<GasStationListPage> createState() => _GasStationListPageState();
}

class _GasStationListPageState extends State<GasStationListPage> {
  /// Période du rafraîchissement automatique.
  ///
  /// Les prix ne bougent que quelques fois par jour, mais la position de
  /// l'utilisateur change en permanence : c'est surtout elle que cette cadence
  /// suit.
  static const Duration _refreshInterval = Duration(minutes: 1);

  late final NearbyStations _nearby = NearbyStations(
    widget.service,
    livePosition: () => _livePosition.confirmed,
  );

  late final LivePosition _livePosition = LivePosition(
    widget.service.watchCoordinates,
  );

  late final FavoriteStations _favorites = FavoriteStations(
    widget.favoritesStore ?? PreferencesFavoriteStationsStore(),
  );

  late final SavedPreferences _preferences = SavedPreferences(
    widget.preferencesStore ?? DeviceUserPreferencesStore(),
  );

  late final PriceAlerts _alerts = PriceAlerts(widget.seenPricesStore);

  late final Future<void> _favoritesLoaded = _favorites.load();

  /// Dernier chargement dont les prix ont été notés dans l'historique.
  DateTime? _recordedAt;

  FuelType _selectedFuel = FuelType.e10;

  GasStationSortCriterion _sortCriterion = GasStationSortCriterion.price;

  /// Enseigne retenue ; `null`, toutes passent.
  String? _selectedBrand;

  /// Prix à ne pas atteindre, en centimes ; `null`, tous passent.
  int? _maxPriceInCents;

  late final LifecycleRefresher _refresher = LifecycleRefresher(
    interval: _refreshInterval,
    onRefresh: () => _nearby.load(silent: true),
    onResume: _checkFavorites,
  );

  @override
  void initState() {
    super.initState();

    _nearby.addListener(_rebuild);
    _nearby.addListener(_followPosition);
    _nearby.addListener(_recordPrices);
    _livePosition.addListener(_correctSearch);
    _favorites.addListener(_rebuild);
    _alerts.addListener(_rebuild);

    unawaited(_favoritesLoaded);
    _restorePreferences();
  }

  /// Rien ne se charge avant les premiers réglages : la demande de position
  /// arriverait sinon avant même de savoir ce qu'on cherche.
  Future<void> _restorePreferences() async {
    await _preferences.load();

    final UserPreferences? saved = _preferences.current;

    if (mounted && saved != null) {
      _start(saved);
    } else if (mounted) {
      _rebuild();
    }
  }

  void _start(UserPreferences preferences) {
    _search(preferences);
    _refresher.start();
    _checkFavorites();
  }

  void _search(UserPreferences preferences) {
    setState(() => _selectFuel(preferences.fuel));
    _nearby.radius = preferences.radius;
    _nearby.load();
  }

  void _onFirstPreferences(UserPreferences preferences) {
    _preferences.save(preferences);
    _start(preferences);
  }

  Future<void> _editPreferences(UserPreferences current) async {
    final UserPreferences? edited = await PreferencesPage.open(
      context,
      initial: current,
      placeSearch: widget.placeSearch,
    );

    if (edited != null && mounted) {
      // L'adresse affichée a pu changer ou disparaître des réglages.
      if (current.savedPlaceAt(_nearby.place) case final SavedPlace shown) {
        _nearby.place = edited.places[shown];
      }

      _preferences.save(edited);
      _search(edited);
      _checkFavorites();
    }
  }

  /// Les carburants des réglages, et non celui regardé à l'instant : changer
  /// de carburant sur la carte n'est pas un nouveau choix.
  Set<FuelType> get _alertFuels => {
    ?_preferences.current?.fuel,
    ?_preferences.current?.secondFuel,
  };

  /// Compare le prix des favoris avec le dernier vu, à l'ouverture et au
  /// retour au premier plan. Sans réseau, la prochaine ouverture s'en charge.
  Future<void> _checkFavorites() async {
    await _favoritesLoaded;

    try {
      final List<GasStation> stations = await widget.service.fetchPricesOf(
        _favorites.ids,
      );

      if (!mounted) {
        return;
      }

      await _alerts.observe(
        stations,
        fuels: _alertFuels,
        favoriteIds: _favorites.ids,
      );
      await widget.priceHistory.record(stations, follow: _favorites.ids);
    } catch (error) {
      debugPrint('Favoris non vérifiés : $error');
    }
  }

  void _recordPrices() {
    final DateTime? loadedAt = _nearby.lastUpdatedAt;

    if (loadedAt != null && loadedAt != _recordedAt) {
      _recordedAt = loadedAt;
      widget.priceHistory.record(_nearby.stations);
    }
  }

  void _toggleFavorite(GasStation station) {
    _favorites.toggle(station.id);

    if (_favorites.contains(station.id)) {
      _alerts.startFrom(station, _alertFuels);
      widget.priceHistory.record([station], follow: {station.id});
    }
  }

  @override
  void dispose() {
    _refresher.dispose();
    _nearby.dispose();
    _livePosition.dispose();
    _favorites.dispose();
    _alerts.dispose();
    _preferences.dispose();

    super.dispose();
  }

  void _rebuild() => setState(() {});

  UserCoordinates? get _bestKnownPosition =>
      _livePosition.confirmed ?? _nearby.userCoordinates;

  void _correctSearch() {
    if (_livePosition.value case final UserCoordinates position) {
      _nearby.correctWith(position);
    }
  }

  /// Le point affiché sur la carte, sans attendre ; sinon, la meilleure
  /// position que l'appareil donne.
  Future<UserCoordinates> _locate() async {
    final UserCoordinates? live = _livePosition.confirmed;

    if (live != null && live.isPrecise) {
      return live;
    }

    final UserCoordinates fresh = await widget.service.currentCoordinates();

    return fresh.orBetter(_bestKnownPosition);
  }

  /// Le navigateur repose sa question ; l'appli Android ouvre les réglages, et
  /// la recherche repart au retour.
  Future<void> _activatePosition(MissingPositionCause cause) async {
    if (!await widget.service.openPositionSettings(cause)) {
      await _nearby.load();
    }
  }

  /// Le suivi attend une première position : lancé avant, il poserait une
  /// seconde demande d'autorisation.
  void _followPosition() {
    if (_nearby.userCoordinates != null) {
      _livePosition.start();
    }
  }

  /// Stations à montrer pour le carburant choisi, ruptures comprises.
  List<GasStation> get _offeringStations => _nearby.stations
      .where((station) => station.isListedFor(_selectedFuel))
      .toList();

  List<GasStationGroup> get _visibleGroups => GasStationGrouper.forDisplay(
    PriceFilter.apply(
      BrandFilter.apply(_nearby.stations, _selectedBrand),
      fuel: _selectedFuel,
      limitInCents: _maxPriceInCents,
    ),
    fuel: _selectedFuel,
    sortCriterion: _sortCriterion,
  );

  String _headerTitle(int count) => _nearby.isLoading
      ? 'Recherche…'
      : '$count station${count > 1 ? 's' : ''}';

  void _onFuelChanged(FuelType fuel) => setState(() => _selectFuel(fuel));

  /// Un prix maximum ne vaut que pour son carburant : 2 € laisserait passer
  /// tout l'E85.
  void _selectFuel(FuelType fuel) {
    if (fuel != _selectedFuel) {
      _maxPriceInCents = null;
    }

    _selectedFuel = fuel;
  }

  PriceFilterChoice get _priceFilter {
    final List<GasStation> offered = BrandFilter.apply(
      _offeringStations,
      _selectedBrand,
    );

    return PriceFilterChoice(
      limits: PriceFilter.limitsFor(offered, _selectedFuel),
      total: offered.length,
      selected: _maxPriceInCents,
      onChanged: (cents) => setState(() => _maxPriceInCents = cents),
    );
  }

  /// Changement Prix / Distance : inutile de refaire un appel API.
  void _onSortChanged(GasStationSortCriterion criterion) =>
      setState(() => _sortCriterion = criterion);

  void _onBrandChanged(String? brand) => setState(() => _selectedBrand = brand);

  /// Change le lieu, le rayon et le carburant de la recherche d'un coup.
  Future<void> _choosePlace() async {
    final StationSearch? search = await showPlaceSearchSheet(
      context,
      service: widget.placeSearch,
      initial: StationSearch(
        place: _nearby.place,
        radius: _nearby.radius,
        fuel: _selectedFuel,
      ),
    );

    if (search != null && mounted) {
      setState(() => _selectFuel(search.fuel));

      await _nearby.searchAround(search.place, newRadius: search.radius);
    }
  }

  Car get _car => _preferences.current?.car ?? const Car();

  SavedPlace? get _savedPlace =>
      _preferences.current?.savedPlaceAt(_nearby.place);

  void _showSavedPlace(SavedPlace? kind) =>
      _nearby.searchAround(_preferences.current?.places[kind]);

  /// Ouvre la fiche d'une station.
  void _openDetail(GasStation station, {required bool isCheapest}) {
    GasStationDetailPage.open(
      context,
      station: station,
      fuel: _selectedFuel,
      radius: _nearby.radius,
      userCoordinates: _bestKnownPosition,
      locate: _locate,
      isCheapest: isCheapest,
      savedDeparture: _savedPlace == null ? null : _nearby.place?.coordinates,
      departureLabel: _savedPlace?.from,
      car: _car,
      checkedAt: _nearby.lastUpdatedAt,
    );
  }

  void _openTrip() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => TripPage(
        service: widget.service,
        fuel: _selectedFuel,
        locate: _locate,
        places: _preferences.current?.places ?? const {},
        car: _car,
        placeSearch: widget.placeSearch,
      ),
    ),
  );

  void _openFavorites() {
    final UserCoordinates? coordinates = _nearby.origin;

    if (coordinates == null) {
      return;
    }

    FavoritesPage.open(
      context,
      favorites: _favorites,
      service: widget.service,
      fuel: _selectedFuel,
      radius: _nearby.radius,
      userCoordinates: coordinates,
      lastPosition: _bestKnownPosition,
      locate: _locate,
      secondFuelOf: _preferences.current?.companionOf,
      car: _car,
      alerts: _alerts,
      alertFuels: _alertFuels,
    );
  }

  @override
  Widget build(BuildContext context) {
    final UserPreferences? preferences = _preferences.current;

    if (!_preferences.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (preferences == null) {
      return PreferencesPage(
        onSaved: _onFirstPreferences,
        placeSearch: widget.placeSearch,
      );
    }

    final List<GasStationGroup> groups = _visibleGroups;
    final List<BrandCount> brands = BrandFilter.availableBrands(
      _offeringStations,
    );
    final String? errorMessage = _nearby.errorMessage;
    final SavedPlace? savedPlace = _savedPlace;
    final List<SavedPlace> savedPlaces = [
      for (final kind in SavedPlace.values)
        if (preferences.places.containsKey(kind)) kind,
    ];

    final List<Widget> savedPlaceActions = [
      for (final kind in savedPlaces)
        OutlinedButton.icon(
          onPressed: () => _showSavedPlace(kind),
          icon: Icon(kind.icon),
          label: Text(kind.label),
        ),
    ];

    if (_nearby.missingPosition case final MissingPositionCause cause) {
      return Scaffold(
        body: SafeArea(
          child: MissingPositionState(
            cause: cause,
            onActivate: () => _activatePosition(cause),
            onSearchPlace: _choosePlace,
            actions: savedPlaceActions,
          ),
        ),
      );
    }

    final List<PriceChange> drops = _alerts.bannerDrops;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (drops.isNotEmpty)
              PriceDropBanner(
                drops: drops,
                onTap: _openFavorites,
                onClose: _alerts.closeBanner,
              ),
            Expanded(
              key: const ValueKey('stations'),
              child: errorMessage != null
                  ? MessageState(
                      icon: Icons.error_outline,
                      iconColor: Theme.of(context).colorScheme.error,
                      message: errorMessage,
                      onRetry: _nearby.load,
                      onSearchPlace: _choosePlace,
                      actions: savedPlaceActions,
                    )
                  : MapListSheet(
                      floatsOnMap: !_nearby.isLoading && groups.isNotEmpty,
                      onRefresh: _nearby.load,
                      listHeader: GasStationListPanel(
                        title: _headerTitle(groups.length),
                        selectedRadius: _nearby.radius,
                        onRadiusChanged: _nearby.changeRadius,
                        sortCriterion: _sortCriterion,
                        selectedFuel: _selectedFuel,
                        onSortChanged: _onSortChanged,
                        onFuelChanged: _onFuelChanged,
                        brands: brands,
                        selectedBrand: _selectedBrand,
                        onBrandChanged: _onBrandChanged,
                        priceFilter: _priceFilter,
                        placeName: savedPlace?.owned ?? _nearby.place?.name,
                        onPlaceTap: _choosePlace,
                      ),
                      mapHeader: GasStationMapHeader(
                        placeName: savedPlace?.label ?? _nearby.place?.name,
                        placeShortcuts: savedPlaces.isEmpty
                            ? null
                            : SavedPlaceBar(
                                places: savedPlaces,
                                selected: savedPlace,
                                onSelected: _showSavedPlace,
                              ),
                        onPlaceTap: _choosePlace,
                        onPlaceCleared: _nearby.place == null
                            ? null
                            : () => _nearby.searchAround(null),
                        selectedRadius: _nearby.radius,
                        onRadiusChanged: _nearby.changeRadius,
                        selectedFuel: _selectedFuel,
                        onFuelChanged: _onFuelChanged,
                        sortCriterion: _sortCriterion,
                        onSortChanged: _onSortChanged,
                        brands: brands,
                        selectedBrand: _selectedBrand,
                        onBrandChanged: _onBrandChanged,
                        priceFilter: _priceFilter,
                      ),
                      // La carte place un repère par point de distribution : le
                      // regroupement est une commodité de lecture propre à la
                      // liste, pas une réalité du terrain.
                      mapBuilder: (coveredInsets, framingInsets) =>
                          GasStationMapBackground(
                            stations: [
                              for (final group in groups) ...group.stations,
                            ],
                            fuel: _selectedFuel,
                            radius: _nearby.radius,
                            userCoordinates: _nearby.userCoordinates,
                            locate: _locate,
                            livePosition: _livePosition,
                            searchCenter: _nearby.place?.coordinates,
                            coveredInsets: coveredInsets,
                            framingInsets: framingInsets,
                            onFavoritesTap: _openFavorites,
                            favoriteDropCount: _alerts.unreadDropCount,
                            onTripTap: _openTrip,
                            onPreferencesTap: () =>
                                _editPreferences(preferences),
                            car: preferences.car,
                            checkedAt: _nearby.lastUpdatedAt,
                          ),
                      sliverBuilder: (peekKey) => StationSheetContent(
                        isLoading: _nearby.isLoading,
                        groups: groups,
                        fuel: _selectedFuel,
                        secondFuel: preferences.companionOf(_selectedFuel),
                        car: preferences.car,
                        radius: _nearby.radius,
                        peekKey: peekKey,
                        maxPriceInCents: _maxPriceInCents,
                        updatedAt: _nearby.lastUpdatedAt,
                        onRetry: _nearby.load,
                        onStationTap: _openDetail,
                        favoriteIds: _favorites.ids,
                        onFavoriteTap: _toggleFavorite,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
