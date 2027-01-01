import 'dart:async';

import 'package:ecofuel/gas_station_detail/gas_station_detail_page.dart';
import 'package:ecofuel/gas_station_detail/service/directions_launcher.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/route_result.dart';
import 'package:ecofuel/gas_station_list/service/route_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 10, 5, 14);

  const coordinates = UserCoordinates(latitude: 47.2184, longitude: -1.5536);

  final station = GasStation(
    id: '44400001',
    address: '12 RUE DE LA JAGUERE',
    city: 'Rezé',
    postalCode: '44400',
    brand: 'Intermarché',
    distanceInKm: 1.2,
    latitude: 47.18,
    longitude: -1.55,
    isOpen24h: true,
    closingTime: null,
    isClosed: false,
    pricesByFuel: const {
      FuelType.e10: 1.669,
      FuelType.sp95: 1.729,
      FuelType.sp98: null,
      FuelType.diesel: 1.639,
    },
    priceUpdatedAtByFuel: {
      FuelType.e10: now.subtract(const Duration(minutes: 8)),
    },
    services: const [
      'Station de gonflage',
      'Lavage automatique',
      'Lavage manuel',
      'Aire de camping-cars',
    ],
  );

  Future<void> pumpDetail(
    WidgetTester tester, {
    RouteService routeService = const _FakeRouteService(minutes: 4),
    bool isCheapest = true,
    DirectionsLauncher directionsLauncher = const DirectionsLauncher(),
    UserCoordinates? known = coordinates,
    Future<UserCoordinates> Function()? locate,
    UserCoordinates? savedDeparture,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GasStationDetailPage(
          station: station,
          fuel: FuelType.e10,
          radius: SearchRadius.fiveKm,
          userCoordinates: known,
          locate: locate,
          isCheapest: isCheapest,
          routeService: routeService,
          directionsLauncher: directionsLauncher,
          now: now,
          savedDeparture: savedDeparture,
          departureLabel: savedDeparture == null ? null : 'depuis la maison',
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('GasStationDetailPage', () {
    testWidgets('affiche la station et le prix du carburant choisi', (
      tester,
    ) async {
      await pumpDetail(tester);

      expect(find.text('E10 · LA MOINS CHÈRE À MOINS DE 5 KM'), findsOneWidget);
      expect(find.text('1,669'), findsOneWidget);
      expect(find.text('Intermarché'), findsOneWidget);
      expect(find.textContaining(', 44400 Rezé\n'), findsOneWidget);
      expect(
        find.textContaining(
          '1,4 km · env. 4 min sans bouchons · ouvert 24h/24',
        ),
        findsOneWidget,
      );
    });

    // Un carburant courant reste listé même absent : savoir qu'il manque
    // évite d'y aller pour rien. Les carburants plus rares ne s'affichent que
    // si la station les vend, sans quoi la plupart des fiches aligneraient
    // E85 et GPLc indisponibles.
    testWidgets(
      'liste les carburants courants, et les rares s\'ils sont vendus',
      (tester) async {
        await pumpDetail(tester);

        expect(find.text('Gazole'), findsOneWidget);
        expect(find.text('1,639 €'), findsOneWidget);
        expect(find.text('SP98'), findsOneWidget);
        expect(find.text('Indisponible'), findsOneWidget);
        expect(find.text('SP95'), findsOneWidget);
        expect(find.text('1,729 €'), findsOneWidget);
        expect(find.text('E85'), findsNothing);
        expect(find.text('GPLc'), findsNothing);
      },
    );

    testWidgets('résume les services et l\'ancienneté du relevé', (
      tester,
    ) async {
      await pumpDetail(tester);

      expect(find.text('24/7'), findsOneWidget);
      expect(find.text('Gonflage'), findsOneWidget);
      expect(find.text('Lavage'), findsOneWidget);
      expect(
        find.text('Prix déclaré par la station il y a 8 min'),
        findsOneWidget,
      );
    });

    testWidgets('situe une station qui n\'est pas la moins chère', (
      tester,
    ) async {
      await pumpDetail(tester, isCheapest: false);

      expect(find.text('E10 · À 1,4 KM'), findsOneWidget);
    });

    testWidgets('se passe de la durée quand l\'itinéraire échoue', (
      tester,
    ) async {
      await pumpDetail(tester, routeService: const _FailingRouteService());

      expect(find.text('Itinéraire'), findsOneWidget);
    });

    testWidgets('n\'attend pas le GPS pour donner une durée', (tester) async {
      final routes = _RecordingRouteService();
      final gps = Completer<UserCoordinates>();
      const vague = UserCoordinates(
        latitude: 47.2184,
        longitude: -1.5536,
        accuracyInMeters: 300,
      );

      await pumpDetail(
        tester,
        routeService: routes,
        known: vague,
        locate: () => gps.future,
      );
      expect(find.text('Itinéraire · env. 3 min'), findsOneWidget);

      gps.complete(
        const UserCoordinates(
          latitude: 47.19,
          longitude: -1.55,
          accuracyInMeters: 15,
        ),
      );
      await tester.pumpAndSettle();
      expect(routes.starts.map((start) => start.latitude), [47.2184, 47.19]);
    });

    testWidgets('ne redemande pas une position déjà précise', (tester) async {
      final routes = _RecordingRouteService();

      await pumpDetail(
        tester,
        routeService: routes,
        locate: () async => fail('position redemandée'),
      );

      expect(routes.starts, [coordinates]);
    });

    testWidgets('garde la dernière position si la nouvelle manque', (
      tester,
    ) async {
      final routes = _RecordingRouteService();

      await pumpDetail(
        tester,
        routeService: routes,
        locate: () async => throw Exception('refusée'),
      );

      expect(routes.starts, [coordinates]);
    });

    testWidgets('ne donne aucune durée depuis une position inconnue ou vague', (
      tester,
    ) async {
      final routes = _RecordingRouteService();

      await pumpDetail(
        tester,
        routeService: routes,
        known: null,
        locate: () async => throw Exception('refusée'),
      );

      expect(find.text('Itinéraire'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await pumpDetail(
        tester,
        routeService: routes,
        known: null,
        locate: () async => const UserCoordinates(
          latitude: 47.19,
          longitude: -1.55,
          accuracyInMeters: 2000,
        ),
      );

      expect(find.text('Itinéraire'), findsOneWidget);
      expect(
        find.textContaining('position trop approximative'),
        findsOneWidget,
      );
      expect(routes.starts, isEmpty);
    });

    testWidgets('ouvre l\'itinéraire dans Google Maps', (tester) async {
      final launcher = _FakeDirectionsLauncher(opens: true);

      await pumpDetail(tester, directionsLauncher: launcher);

      await tester.tap(find.text('Itinéraire · env. 4 min'));
      await tester.pumpAndSettle();

      expect(launcher.openedStations, [station]);
      expect(launcher.starts, [coordinates]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('laisse Google Maps chercher si la position est vague', (
      tester,
    ) async {
      final launcher = _FakeDirectionsLauncher(opens: true);
      const vague = UserCoordinates(
        latitude: 47.19,
        longitude: -1.55,
        accuracyInMeters: 2000,
      );

      await pumpDetail(
        tester,
        directionsLauncher: launcher,
        known: vague,
        locate: () async => vague,
      );
      await tester.tap(find.text('Itinéraire'));
      await tester.pumpAndSettle();

      expect(launcher.starts, [null]);
    });

    testWidgets('durée depuis la maison, itinéraire depuis ma position', (
      tester,
    ) async {
      const home = UserCoordinates(latitude: 47.3, longitude: -1.6);
      final launcher = _FakeDirectionsLauncher(opens: true);
      final routes = _RecordingRouteService();

      await pumpDetail(
        tester,
        routeService: routes,
        directionsLauncher: launcher,
        savedDeparture: home,
      );

      expect(routes.starts, [home]);
      expect(
        find.textContaining('env. 3 min depuis la maison sans bouchons'),
        findsOneWidget,
      );

      await tester.tap(find.text('Itinéraire'));
      await tester.pumpAndSettle();
      expect(launcher.starts, [coordinates]);
    });

    testWidgets('position inconnue : la maison ne sert jamais de départ', (
      tester,
    ) async {
      final launcher = _FakeDirectionsLauncher(opens: true);

      await pumpDetail(
        tester,
        directionsLauncher: launcher,
        known: null,
        savedDeparture: const UserCoordinates(latitude: 47.3, longitude: -1.6),
      );
      await tester.tap(find.text('Itinéraire'));
      await tester.pumpAndSettle();

      expect(launcher.starts, [null]);
    });

    testWidgets('prévient quand Google Maps ne s\'ouvre pas', (tester) async {
      await pumpDetail(
        tester,
        directionsLauncher: _FakeDirectionsLauncher(opens: false),
      );

      await tester.tap(find.text('Itinéraire · env. 4 min'));
      await tester.pump();

      expect(find.text('Impossible d\'ouvrir Google Maps.'), findsOneWidget);
    });
  });

  test('donne la position de départ à Google Maps, guidage compris', () {
    final uri = DirectionsLauncher.uriFor(
      station,
      start: const UserCoordinates(latitude: 47.2, longitude: -1.5),
    );

    expect(uri.queryParameters, {
      'api': '1',
      'origin': '47.2,-1.5',
      'destination': '47.18,-1.55',
      'travelmode': 'driving',
      'dir_action': 'navigate',
    });
  });

  test('vise la station en voiture dans Google Maps', () {
    final uri = DirectionsLauncher.uriFor(station);

    expect(uri.host, 'www.google.com');
    expect(uri.path, '/maps/dir/');
    expect(uri.queryParameters, {
      'api': '1',
      'destination': '47.18,-1.55',
      'travelmode': 'driving',
    });
  });
}

class _FakeDirectionsLauncher implements DirectionsLauncher {
  _FakeDirectionsLauncher({required this.opens});

  final bool opens;
  final List<GasStation> openedStations = [];
  final List<UserCoordinates?> starts = [];

  @override
  Future<bool> open(GasStation station, {UserCoordinates? start}) async {
    openedStations.add(station);
    starts.add(start);

    return opens;
  }
}

class _FakeRouteService implements RouteService {
  const _FakeRouteService({required this.minutes});

  final int minutes;

  @override
  Future<RouteResult> fetchRoute({
    required UserCoordinates start,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async =>
      RouteResult(distanceInKm: 1.4, durationInMinutes: minutes.toDouble());
}

class _FailingRouteService implements RouteService {
  const _FailingRouteService();

  @override
  Future<RouteResult> fetchRoute({
    required UserCoordinates start,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async => throw Exception('Aucun itinéraire disponible.');
}

class _RecordingRouteService extends RouteService {
  _RecordingRouteService();

  final List<UserCoordinates> starts = [];

  @override
  Future<RouteResult> fetchRoute({
    required UserCoordinates start,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async {
    starts.add(start);

    return const RouteResult(distanceInKm: 1, durationInMinutes: 3);
  }
}
