import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/travel_time.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/preferences/model/user_preferences.dart';
import 'package:ecofuel/preferences/service/user_preferences_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../gas_station_list/fake_gas_station_service.dart';
import '../gas_station_list/gas_station_fixture.dart';

const _home = SearchPlace(
  name: '2 Place Bellecour 69002 Lyon',
  latitude: 45.757,
  longitude: 4.832,
);
const _work = SearchPlace(
  name: 'Rue Ampère 69730 Genay',
  latitude: 45.89,
  longitude: 4.84,
);

UserPreferences _preferences(Map<SavedPlace, SearchPlace> places) =>
    UserPreferences(
      fuel: FuelType.e10,
      travelTime: TravelTime.fifteenMinutes,
      places: places,
    );

class _FakePlaceSearch implements PlaceSearchService {
  const _FakePlaceSearch();

  @override
  Future<List<SearchPlace>> search(String query) async =>
      query.contains('bellecour') ? const [_home] : const [_work];
}

void main() {
  FakeGasStationService service({Object? error}) => FakeGasStationService(
    stations: [buildGasStation(id: 'a', price: 1.70, distanceInKm: 1)],
    error: error,
  );

  testWidgets('enregistre les adresses à la première ouverture', (
    tester,
  ) async {
    final store = InMemoryUserPreferencesStore(null);
    await pumpGasStationListPage(
      tester,
      service(),
      preferencesStore: store,
      placeSearch: const _FakePlaceSearch(),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(FuelType.e10.label));
    await tester.pump();

    for (final (label, typed, place) in [
      ('Maison', 'bellecour', _home),
      ('Travail', 'ampere', _work),
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), typed);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.text(place.name));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Voir les stations'));
    await tester.pumpAndSettle();

    expect(store.saved!.places[SavedPlace.home]!.name, _home.name);
    expect(store.saved!.places[SavedPlace.work]!.name, _work.name);
    expect(find.text('Maison'), findsOneWidget);
    expect(find.text('Travail'), findsOneWidget);
  });

  testWidgets('cherche autour de la maison, du travail, puis de moi', (
    tester,
  ) async {
    final fake = service();
    await pumpGasStationListPage(
      tester,
      fake,
      preferencesStore: InMemoryUserPreferencesStore(
        _preferences({SavedPlace.home: _home, SavedPlace.work: _work}),
      ),
    );
    await tester.pumpAndSettle();
    expect(fake.lastCoordinates!.latitude, 47.2184);

    await tester.tap(find.text('Maison'));
    await tester.pumpAndSettle();
    expect(fake.lastCoordinates!.latitude, _home.latitude);
    expect(find.text('Maison · 15 min'), findsOneWidget);

    await tester.tap(find.text('Travail'));
    await tester.pumpAndSettle();
    expect(fake.lastCoordinates!.latitude, _work.latitude);

    await tester.tap(find.text('Autour de moi'));
    await tester.pumpAndSettle();
    expect(fake.lastCoordinates!.latitude, 47.2184);
  });

  testWidgets('sans adresse, la carte ne montre pas les raccourcis', (
    tester,
  ) async {
    await pumpGasStationListPage(tester, service());
    await tester.pumpAndSettle();

    expect(find.text('Maison'), findsNothing);
    expect(find.text('Autour de moi'), findsNothing);
  });

  testWidgets('effacer l\'adresse affichée ramène à ma position', (
    tester,
  ) async {
    final fake = service();
    final store = InMemoryUserPreferencesStore(
      _preferences({SavedPlace.home: _home}),
    );
    await pumpGasStationListPage(tester, fake, preferencesStore: store);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maison'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mes réglages'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Effacer : Maison'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Effacer : Maison'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Effacer : Maison'));
    await tester.pump();
    await tester.tap(find.text('Voir les stations'));
    await tester.pumpAndSettle();

    expect(store.saved!.places, isEmpty);
    expect(fake.lastCoordinates!.latitude, 47.2184);
    expect(find.text('Autour de moi · 15 min'), findsOneWidget);
  });

  testWidgets('position introuvable : la maison reste proposée', (
    tester,
  ) async {
    final fake = service(error: Exception('Position introuvable'));
    await pumpGasStationListPage(
      tester,
      fake,
      preferencesStore: InMemoryUserPreferencesStore(
        _preferences({SavedPlace.home: _home}),
      ),
    );
    await tester.pumpAndSettle();
    fake.error = null;
    await tester.tap(find.text('Maison'));
    await tester.pumpAndSettle();

    expect(fake.lastCoordinates!.latitude, _home.latitude);
    expect(find.text('Maison · 15 min'), findsOneWidget);
  });

  test('garde les adresses sur l\'appareil', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final preferences = SharedPreferencesAsync();
    final store = DeviceUserPreferencesStore(preferences);

    await store.save(
      _preferences({SavedPlace.home: _home, SavedPlace.work: _work}),
    );
    final loaded = (await store.load())!.places;
    expect(loaded[SavedPlace.home]!.name, _home.name);
    expect(loaded[SavedPlace.work]!.longitude, _work.longitude);

    await store.save(_preferences({SavedPlace.work: _work}));
    expect((await store.load())!.places.keys, [SavedPlace.work]);

    // Une adresse abîmée se perd seule : le carburant reste réglé.
    await preferences.setString('workPlace', '{abîmé');
    final damaged = await store.load();
    expect(damaged!.fuel, FuelType.e10);
    expect(damaged.places, isEmpty);
  });
}
