import 'package:ecofuel/price_history/enum/history_period.dart';
import 'package:ecofuel/price_history/enum/price_verdict.dart';
import 'package:ecofuel/price_history/model/price_history.dart';
import 'package:ecofuel/price_history/model/price_window.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 31, 12);

  DateTime daysAgo(num days) =>
      now.subtract(Duration(minutes: (days * 24 * 60).round()));

  /// Un prix par ligne : valeur, depuis combien de jours, vu jusqu'à quand.
  PriceHistory historyOf(List<(double, num, num)> points) => points.fold(
    const PriceHistory(),
    (history, point) => history.adding(
      PricePoint(
        price: point.$1,
        since: daysAgo(point.$2),
        seenUntil: daysAgo(point.$3),
      ),
    ),
  );

  PriceWindow windowOf(
    List<(double, num, num)> points, {
    HistoryPeriod period = HistoryPeriod.month,
  }) => PriceWindow.of(historyOf(points), period: period, now: now);

  group('courbe en escalier', () {
    test('un prix vaut jusqu\'au suivant', () {
      final window = windowOf([(1.7, 10, 6), (1.65, 5.5, 0)]);

      expect(window.priceAt(daysAgo(9)), 1.7);
      expect(window.priceAt(daysAgo(5.6)), 1.7);
      expect(window.priceAt(daysAgo(5.5)), 1.65);
      expect(window.priceAt(now), 1.65);
      expect(window.hasGaps, isFalse);
    });

    test('ne prétend pas connaître les jours non vus', () {
      final window = windowOf([(1.7, 20, 18), (1.65, 5, 0)]);

      expect(window.priceAt(daysAgo(19)), 1.7);
      expect(window.priceAt(daysAgo(10)), isNull);
      expect(window.hasGaps, isTrue);
    });

    test('un prix redéclaré ne fait qu\'une marche', () {
      final window = windowOf([(1.7, 12, 11), (1.7, 11, 10), (1.65, 10, 0)]);

      expect(window.steps, hasLength(2));
      expect(window.highest!.from, daysAgo(12));
      expect(window.highest!.to, daysAgo(10));
    });

    test('coupe à la période, sans perdre le prix en cours', () {
      const points = [(1.8, 100, 41), (1.7, 40, 11), (1.65, 10, 0)];

      final month = windowOf(points);
      expect(month.steps.map((step) => step.price), [1.7, 1.65]);
      expect(month.start, daysAgo(30));

      final halfYear = windowOf(points, period: HistoryPeriod.halfYear);
      expect(halfYear.steps, hasLength(3));
      expect(halfYear.start, daysAgo(100));
    });

    test('relie un point de la largeur à un instant, et retour', () {
      final window = windowOf([(1.7, 10, 0)]);

      expect(window.instantAt(0), daysAgo(10));
      expect(window.instantAt(.5), daysAgo(5));
      expect(window.instantAt(3), now);
      expect(window.fractionOf(daysAgo(5)), .5);
    });
  });

  test('donne le plus bas et le plus haut, au plus récent', () {
    final window = windowOf([
      (1.65, 20, 15),
      (1.75, 15, 10),
      (1.65, 10, 5),
      (1.7, 5, 0),
    ]);

    expect(window.lowest!.price, 1.65);
    expect(window.lowest!.from, daysAgo(10));
    expect(window.highest!.price, 1.75);
  });

  group('phrase', () {
    test('compare le prix du jour à la moyenne, au centime près', () {
      final window = windowOf([(1.7, 20, 0)]);

      expect(window.average, closeTo(1.7, 1e-9));
      expect(window.verdictFor(1.69), PriceVerdict.cheaper);
      expect(window.verdictFor(1.691), PriceVerdict.usual);
      expect(window.verdictFor(1.709), PriceVerdict.usual);
      expect(window.verdictFor(1.71), PriceVerdict.dearer);
    });

    test('pèse chaque prix par sa durée', () {
      final window = windowOf([(1.6, 20, 2), (1.8, 2, 0)]);

      expect(window.average, closeTo(1.62, 1e-9));
    });

    test('se tait avec moins d\'une semaine de prix, ou sans prix', () {
      expect(windowOf([(1.7, 6, 3), (1.6, 3, 0)]).verdictFor(1.6), isNull);
      expect(windowOf([(1.7, 20, 0)]).verdictFor(null), isNull);
    });
  });

  test('un historique vide ne casse rien', () {
    final window = windowOf([]);

    expect(window.steps, isEmpty);
    expect(window.lowest, isNull);
    expect(window.highest, isNull);
    expect(window.average, isNull);
    expect(window.verdictFor(1.7), isNull);
    expect(window.priceAt(now), isNull);
  });

  group('PriceHistory', () {
    test('une même date prolonge ou corrige le prix, sans doublon', () {
      final history = historyOf([(1.7, 10, 8), (1.7, 10, 2), (1.71, 10, 5)]);

      expect(history.points.single.price, 1.71);
      expect(history.points.single.seenUntil, daysAgo(2));
    });

    test('range un prix plus ancien appris après coup', () {
      final history = historyOf([(1.6, 1, 0), (1.7, 5, .5)]);

      expect(history.points.map((point) => point.price), [1.7, 1.6]);
    });

    test('oublie ce qui dépasse six mois', () {
      final history = historyOf([(1.9, 300, 250), (1.8, 240, 1), (1.7, 1, 0)]);

      expect(history.points.map((point) => point.price), [1.8, 1.7]);
    });

    test('attend un vrai changement, ou une semaine, pour se montrer', () {
      expect(historyOf([]).isWorthShowing, isFalse);
      expect(historyOf([(1.7, 20, 0)]).isWorthShowing, isFalse);
      expect(historyOf([(1.7, 2, 1), (1.7, 1, 0)]).isWorthShowing, isFalse);
      expect(historyOf([(1.7, 8, 1), (1.7, 1, 0)]).isWorthShowing, isTrue);
      expect(historyOf([(1.7, 2, 1), (1.68, 1, 0)]).isWorthShowing, isTrue);
    });

    test('n\'écrit pas deux fois la même chose dans l\'heure', () {
      final history = historyOf([(1.7, 10, 0)]);
      PricePoint again(double price, Duration later) => PricePoint(
        price: price,
        since: daysAgo(10),
        seenUntil: now.add(later),
      );

      expect(
        history.learnsFrom(again(1.7, const Duration(minutes: 5))),
        isFalse,
      );
      expect(history.learnsFrom(again(1.7, const Duration(hours: 2))), isTrue);
      expect(history.learnsFrom(again(1.6, Duration.zero)), isTrue);
    });
  });
}
