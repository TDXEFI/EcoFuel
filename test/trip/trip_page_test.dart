import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/trip/model/trip_route.dart';
import 'package:ecofuel/trip/service/trip_service.dart';
import 'package:ecofuel/trip/trip_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gas_station_list/fake_gas_station_service.dart';
import '../gas_station_list/gas_station_fixture.dart';

const _work = SearchPlace(
  name: 'Rue Ampère 69730 Genay',
  latitude: 45.89,
  longitude: 4.84,
);

class _FakeTripService implements TripService {
  _FakeTripService({this.fails = false});

  bool fails;
  UserCoordinates? lastStart;

  @override
  Future<TripRoute> fetchRoute(
    UserCoordinates start,
    UserCoordinates end,
  ) async {
    lastStart = start;

    if (fails) {
      throw Exception('panne');
    }

    return const TripRoute(
      points: [],
      distanceInKm: 465.1,
      durationInMinutes: 281,
    );
  }
}

void main() {
  const here = UserCoordinates(latitude: 47.2, longitude: -1.5);

  Future<void> pumpTrip(
    WidgetTester tester,
    _FakeTripService trips, {
    Future<UserCoordinates> Function()? locate,
  }) => tester.pumpWidget(
    MaterialApp(
      home: TripPage(
        service: FakeGasStationService(
          stations: [
            buildGasStation(id: 'a', price: 1.9, distanceInKm: 12, city: 'A'),
            buildGasStation(id: 'b', price: 1.7, distanceInKm: 80, city: 'B'),
            buildGasStation(id: 'c', price: null, distanceInKm: 90, city: 'C'),
          ],
        ),
        fuel: FuelType.e10,
        locate: locate ?? () async => here,
        places: const {SavedPlace.work: _work},
        tripService: trips,
      ),
    ),
  );

  testWidgets('montre les stations du trajet, la moins chère en tête', (
    tester,
  ) async {
    final trips = _FakeTripService();
    await pumpTrip(tester, trips);
    expect(find.textContaining('Choisis ton arrivée'), findsOneWidget);

    await tester.tap(find.text('Vers : Travail'));
    await tester.pumpAndSettle();

    expect(trips.lastStart, here);
    expect(find.text('Rue Ampère 69730 Genay'), findsOneWidget);
    expect(
      find.textContaining('465 km · env. 4 h 41 sans bouchons · 2 stations'),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.textContaining('B · 80 km')).dy,
      lessThan(tester.getTopLeft(find.textContaining('A · 12 km')).dy),
    );
    expect(find.textContaining('10 € de moins sur 50 L'), findsOneWidget);
  });

  testWidgets('dit ce qui manque, et réessaie', (tester) async {
    final trips = _FakeTripService(fails: true);
    await pumpTrip(tester, trips);
    await tester.tap(find.text('Vers : Travail'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Impossible de calculer'), findsOneWidget);

    trips.fails = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('465 km'), findsOneWidget);
  });

  testWidgets('sans position, demande un départ', (tester) async {
    await pumpTrip(
      tester,
      _FakeTripService(),
      locate: () async => throw Exception('refus'),
    );
    await tester.tap(find.text('Vers : Travail'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('choisis une adresse de départ'),
      findsOneWidget,
    );
  });
}
