import 'dart:async';

import 'package:ecofuel/gas_station_list/model/nearby_stations.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import 'fake_gas_station_service.dart';
import 'gas_station_fixture.dart';

const _lyon = SearchPlace(name: 'Lyon', latitude: 45.76, longitude: 4.83);

/// La position ne répond qu'au signal du test.
class _SlowPositionService extends FakeGasStationService {
  _SlowPositionService({super.stations});

  final Completer<UserCoordinates> position = Completer();

  @override
  Future<UserCoordinates> currentCoordinates() => position.future;
}

/// GPS muet ; la position approchée répond, ou non.
class _SilentGps extends GeolocatorPlatform {
  _SilentGps({this.approximate, this.refuses = false});

  final Position? approximate;
  final bool refuses;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => null;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) {
    if (refuses) {
      return Future.error(const PermissionDeniedException('non'));
    }

    final bool precise = locationSettings?.accuracy == LocationAccuracy.high;

    return precise || approximate == null
        ? Completer<Position>().future
        : Future.value(approximate);
  }
}

void main() {
  group('Position introuvable', () {
    testWidgets('passe à la position approchée quand le GPS se tait', (
      tester,
    ) async {
      GeolocatorPlatform.instance = _SilentGps(
        approximate: Position(
          latitude: 45.79,
          longitude: 4.84,
          timestamp: DateTime(2026),
          accuracy: 900,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
      );
      UserCoordinates? found;
      unawaited(
        const GeolocatorUserLocator().currentCoordinates().then(
          (value) => found = value,
        ),
      );

      await tester.pump(const Duration(seconds: 5));
      expect(found, isNull);

      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(found?.latitude, 45.79);
    });

    testWidgets('abandonne avec un message au lieu de chercher sans fin', (
      tester,
    ) async {
      GeolocatorPlatform.instance = _SilentGps();
      Object? failure;
      unawaited(
        const GeolocatorUserLocator().currentCoordinates().then(
          (_) {},
          onError: (Object error) => failure = error,
        ),
      );

      await tester.pump(const Duration(seconds: 9));
      expect(failure, isNull);

      await tester.pump(const Duration(seconds: 13));
      await tester.pump();
      expect(failure.toString(), contains('cherchez une ville'));
    });

    testWidgets('dit tout de suite que la position est refusée', (
      tester,
    ) async {
      GeolocatorPlatform.instance = _SilentGps(refuses: true);

      await expectLater(
        const GeolocatorUserLocator().currentCoordinates(),
        throwsA(
          predicate((error) => error.toString().contains('a été refusée')),
        ),
      );
    });

    test('une ville choisie n\'attend pas la position', () async {
      final service = _SlowPositionService(
        stations: [buildGasStation(id: 'a', price: 1.70, distanceInKm: 1)],
      );
      final nearby = NearbyStations(service);
      final Future<void> aroundMe = nearby.load();

      expect(nearby.isLoading, isTrue);

      await nearby.searchAround(_lyon);

      expect(nearby.isLoading, isFalse);
      expect(nearby.stations, hasLength(1));
      expect(nearby.origin?.latitude, 45.76);

      // L'ancienne recherche échoue après coup : la ville reste affichée.
      service.position.completeError(Exception('introuvable'));
      await aroundMe;

      expect(nearby.errorMessage, isNull);
      expect(nearby.stations, hasLength(1));
      expect(nearby.isLoading, isFalse);
    });

    testWidgets('l\'écran d\'erreur propose de chercher une ville', (
      tester,
    ) async {
      await pumpGasStationListPage(
        tester,
        FakeGasStationService(error: Exception('Position introuvable')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GasStationCard), findsNothing);

      await tester.tap(find.text('Chercher une ville'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
    });
  });
}
