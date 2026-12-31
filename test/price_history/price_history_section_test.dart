import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/price_history/model/price_history.dart';
import 'package:ecofuel/price_history/service/price_history_service.dart';
import 'package:ecofuel/price_history/widget/price_curve.dart';
import 'package:ecofuel/price_history/widget/price_history_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gas_station_list/gas_station_fixture.dart';

void main() {
  final now = DateTime(2026, 12, 31, 12);

  PricePoint point(double price, int since, int seenUntil) => PricePoint(
    price: price,
    since: now.subtract(Duration(days: since)).toUtc(),
    seenUntil: now.subtract(Duration(days: seenUntil)).toUtc(),
  );

  final month = [point(1.749, 20, 10), point(1.689, 10, 0)];

  Future<void> pumpSection(
    WidgetTester tester,
    List<PricePoint> points, {
    bool isOnline = true,
    bool isOld = false,
    bool reducesMotion = false,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 800),
            disableAnimations: reducesMotion,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: PriceHistorySection(
                station: buildGasStation(
                  id: '1',
                  price: 1.689,
                  distanceInKm: 1,
                  isOld: isOld,
                ),
                fuel: FuelType.e10,
                service: _FixedHistory(points, isOnline: isOnline),
                now: now,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('montre la courbe, ses repères et la phrase', (tester) async {
    await pumpSection(tester, month);
    await tester.pumpAndSettle();

    expect(find.byType(PriceCurve), findsOneWidget);
    expect(
      find.textContaining('Moins cher que d\'habitude', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Le plus bas'), findsOneWidget);
    expect(find.text('1,749 €'), findsOneWidget);
    expect(find.text('6 mois'), findsNothing);
  });

  testWidgets('un toucher donne le jour et le prix', (tester) async {
    await pumpSection(tester, month);
    await tester.pumpAndSettle();

    final Rect curve = tester.getRect(find.byType(PriceCurve));
    await tester.tapAt(curve.centerLeft + Offset(curve.width / 4, 0));
    await tester.pumpAndSettle();

    expect(find.text('16 déc. : 1,749 €'), findsOneWidget);
  });

  testWidgets('se décrit aux lecteurs d\'écran', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpSection(tester, month);
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(
        'Courbe du prix de l\'E10 sur 30 jours, depuis le 11 décembre. '
        'Le plus bas : 1,689 €, le 21 décembre. '
        'Le plus haut : 1,749 €, le 11 décembre. '
        'Aujourd\'hui : 1,689 €. Moins cher que d\'habitude',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('propose six mois quand on remonte assez loin', (tester) async {
    await pumpSection(tester, [point(1.849, 90, 40), ...month]);
    await tester.pumpAndSettle();
    expect(find.text('1,849 €'), findsNothing);

    await tester.tap(find.text('6 mois'));
    await tester.pumpAndSettle();
    expect(find.text('1,849 €'), findsOneWidget);
  });

  testWidgets('ne conclut rien d\'un prix ancien', (tester) async {
    await pumpSection(tester, month, isOld: true);
    await tester.pumpAndSettle();

    expect(find.byType(PriceCurve), findsOneWidget);
    expect(
      find.textContaining('d\'habitude', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('dit quand il n\'y a pas encore d\'historique', (tester) async {
    for (final points in [
      <PricePoint>[],
      [point(1.689, 3, 0)],
      [point(1.689, 2, 1), point(1.689, 1, 0)],
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpSection(tester, points);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.textContaining('Pas encore d\'historique'), findsOneWidget);
      expect(find.byType(PriceCurve), findsNothing);
    }
  });

  testWidgets('hors ligne, le dit et montre ce qu\'il a', (tester) async {
    await pumpSection(tester, month, isOnline: false);
    await tester.pumpAndSettle();

    expect(find.byType(PriceCurve), findsOneWidget);
    expect(find.textContaining('Hors ligne'), findsOneWidget);
  });

  testWidgets('se dessine d\'un coup si les animations sont réduites', (
    tester,
  ) async {
    await pumpSection(tester, month, reducesMotion: true);
    await tester.pump(const Duration(milliseconds: 10));

    expect(
      tester
          .widget<TweenAnimationBuilder<double>>(
            find.byType(TweenAnimationBuilder<double>),
          )
          .duration,
      Duration.zero,
    );
  });

  testWidgets('tient sur un écran de 320 px', (tester) async {
    await pumpSection(tester, [point(1.849, 90, 40), ...month], width: 320);
    await tester.pumpAndSettle();

    expect(find.byType(PriceCurve), findsOneWidget);
    expect(find.textContaining('En pointillé'), findsNothing);

    await tester.tap(find.text('6 mois'));
    await tester.pumpAndSettle();

    expect(find.textContaining('En pointillé'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FixedHistory extends PriceHistoryService {
  const _FixedHistory(this.points, {required this.isOnline});

  final List<PricePoint> points;
  final bool isOnline;

  @override
  Future<OpenedHistory> open(GasStation station, {DateTime? now}) =>
      Future.delayed(
        const Duration(milliseconds: 10),
        () =>
            (prices: {FuelType.e10: PriceHistory(points)}, isOnline: isOnline),
      );
}
