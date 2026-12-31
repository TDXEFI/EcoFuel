import 'package:ecofuel/gas_station_list/formatter/price_text.dart';
import 'package:ecofuel/price_history/enum/history_period.dart';
import 'package:ecofuel/price_history/enum/price_verdict.dart';
import 'package:ecofuel/price_history/model/price_history.dart';

/// Une marche de la courbe : un prix, et les instants où il est connu.
class PriceStep {
  const PriceStep({required this.price, required this.from, required this.to});

  final double price;
  final DateTime from;
  final DateTime to;

  Duration get length => to.difference(from);
}

/// Les prix d'une station sur une période, tels que la courbe les montre.
class PriceWindow {
  const PriceWindow._({
    required this.start,
    required this.end,
    required this.steps,
  });

  /// La courbe commence au premier prix connu, plutôt que par un long vide.
  factory PriceWindow.of(
    PriceHistory history, {
    required HistoryPeriod period,
    required DateTime now,
  }) {
    final DateTime end = now.toUtc();
    final DateTime limit = end.subtract(period.length);
    final List<PricePoint> points = history.points;
    final List<PriceStep> steps = [];

    for (final (index, point) in points.indexed) {
      final DateTime? next = index + 1 < points.length
          ? points[index + 1].since
          : null;
      final DateTime to = _earliest(_endOf(point, next), end);
      final DateTime from = point.since.isBefore(limit) ? limit : point.since;

      if (to.isBefore(from)) {
        continue;
      }

      // Le même prix redéclaré prolonge la marche : elle date de son début.
      if (steps.lastOrNull case final PriceStep last
          when last.price == point.price && !from.isAfter(last.to)) {
        steps.last = PriceStep(price: last.price, from: last.from, to: to);
      } else {
        steps.add(PriceStep(price: point.price, from: from, to: to));
      }
    }

    return PriceWindow._(
      start: steps.isEmpty ? limit : steps.first.from,
      end: end,
      steps: steps,
    );
  }

  /// Entre deux passages à plus d'un jour d'écart, la station a pu changer son
  /// prix plusieurs fois sans que l'application le voie.
  static const Duration _unseenAfter = Duration(days: 1);

  /// Moins d'une semaine de prix ne dit rien d'une habitude.
  static const Duration _enoughToJudge = Duration(days: 7);

  /// Un centime, comme pour les alertes.
  static const int _noticeable = 10;

  final DateTime start;
  final DateTime end;
  final List<PriceStep> steps;

  /// Un prix vaut jusqu'au suivant, sauf trou dans ce qu'on a pu voir.
  static DateTime _endOf(PricePoint point, DateTime? next) =>
      next == null ||
          next.difference(point.seenUntil) > _unseenAfter ||
          next.isBefore(point.since)
      ? point.seenUntil
      : next;

  static DateTime _earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;

  /// Le plus récent des plus bas, celui dont on se souvient.
  PriceStep? get lowest => _extreme((price, best) => price <= best);

  PriceStep? get highest => _extreme((price, best) => price >= best);

  PriceStep? _extreme(bool Function(double price, double best) wins) {
    PriceStep? best;

    for (final step in steps) {
      if (best == null || wins(step.price, best.price)) {
        best = step;
      }
    }

    return best;
  }

  /// Vrai si une partie de la période n'a pas été vue.
  bool get hasGaps {
    for (int index = 1; index < steps.length; index++) {
      if (steps[index].from.isAfter(steps[index - 1].to)) {
        return true;
      }
    }

    return false;
  }

  Duration get _known =>
      steps.fold(Duration.zero, (total, step) => total + step.length);

  /// Moyenne pondérée par la durée : un prix tenu dix jours compte dix fois
  /// plus qu'un prix d'un jour.
  double? get average {
    final int seconds = _known.inSeconds;

    return seconds == 0
        ? null
        : steps.fold(
                0.0,
                (total, step) => total + step.price * step.length.inSeconds,
              ) /
              seconds;
  }

  /// `null` quand on n'a pas assez de recul pour le dire.
  PriceVerdict? verdictFor(double? price) {
    final double? average = this.average;

    if (price == null || average == null || _known < _enoughToJudge) {
      return null;
    }

    final int difference =
        PriceText.thousandths(price) - PriceText.thousandths(average);

    if (difference.abs() < _noticeable) {
      return PriceVerdict.usual;
    }

    return difference < 0 ? PriceVerdict.cheaper : PriceVerdict.dearer;
  }

  /// L'instant à [fraction] de la largeur, de 0 à gauche à 1 à droite.
  DateTime instantAt(double fraction) =>
      start.add(end.difference(start) * fraction.clamp(0.0, 1.0));

  double fractionOf(DateTime instant) {
    final int length = end.difference(start).inSeconds;

    return length == 0 ? 1 : instant.difference(start).inSeconds / length;
  }

  /// Le prix à cet instant ; `null` s'il n'a pas été vu.
  double? priceAt(DateTime instant) => steps
      .where(
        (step) => !instant.isBefore(step.from) && !instant.isAfter(step.to),
      )
      .lastOrNull
      ?.price;
}
