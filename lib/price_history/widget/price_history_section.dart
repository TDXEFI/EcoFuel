import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/formatter/price_text.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/price_history/enum/history_period.dart';
import 'package:ecofuel/price_history/enum/price_verdict.dart';
import 'package:ecofuel/price_history/formatter/day_text.dart';
import 'package:ecofuel/price_history/model/price_history.dart';
import 'package:ecofuel/price_history/model/price_window.dart';
import 'package:ecofuel/price_history/service/price_history_service.dart';
import 'package:ecofuel/price_history/widget/price_curve.dart';
import 'package:ecofuel/price_history/widget/price_history_stats.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Comment le prix d'un carburant a bougé dans une station.
class PriceHistorySection extends StatefulWidget {
  const PriceHistorySection({
    super.key,
    required this.station,
    required this.fuel,
    this.service = const PriceHistoryService(),
    this.now,
  });

  final GasStation station;
  final FuelType fuel;
  final PriceHistoryService service;

  /// N'existe que pour rendre la période testable.
  final DateTime? now;

  @override
  State<PriceHistorySection> createState() => _PriceHistorySectionState();
}

class _PriceHistorySectionState extends State<PriceHistorySection> {
  static const double _maxWidth = 640;

  late final DateTime _now = widget.now ?? DateTime.now();

  /// `null` pendant le chargement.
  OpenedHistory? _opened;

  HistoryPeriod _period = HistoryPeriod.month;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();

    _open();
  }

  Future<void> _open() async {
    final OpenedHistory opened = await widget.service.open(
      widget.station,
      now: _now,
    );

    if (mounted) {
      setState(() => _opened = opened);
    }
  }

  void _changePeriod(HistoryPeriod period) => setState(() {
    _period = period;
    _selected = null;
  });

  /// « de l'E10 », « du gazole », « du SP98 ».
  String get _ofFuel => switch (widget.fuel) {
    FuelType.e10 || FuelType.e85 => 'de l\'${widget.fuel.label}',
    FuelType.diesel => 'du gazole',
    _ => 'du ${widget.fuel.label}',
  };

  /// Six mois ne se proposent que s'ils montrent plus que trente jours.
  static bool _reachesBeyondMonth(PriceHistory history, DateTime now) =>
      now.difference(history.points.first.since) > HistoryPeriod.month.length;

  @override
  Widget build(BuildContext context) {
    final OpenedHistory? opened = _opened;
    final PriceHistory history =
        opened?.prices[widget.fuel] ?? const PriceHistory();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Prix $_ofFuel ici',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.colors.onSurface,
              ),
            ),
          ),
          if (opened == null)
            const _Loading()
          // Un seul prix connu tracerait une ligne plate sans rien apprendre.
          else if (history.points.length < 2)
            _Note(
              opened.isOnline
                  ? 'Pas encore d\'historique. L\'État ne publie que le prix '
                        'du moment : la courbe se dessine avec les prix que '
                        'tu vois passer ici.'
                  : 'Hors ligne, et pas encore d\'historique sur cet appareil.',
              icon: opened.isOnline ? Icons.show_chart : Icons.cloud_off,
            )
          else
            ..._buildCurve(context, history, isOnline: opened.isOnline),
        ],
      ),
    );
  }

  List<Widget> _buildCurve(
    BuildContext context,
    PriceHistory history, {
    required bool isOnline,
  }) {
    final PriceWindow window = PriceWindow.of(
      history,
      period: _period,
      now: _now,
    );
    final double? today = widget.station.priceFor(widget.fuel);
    // Un prix ancien est peut-être faux : ne rien en conclure.
    final PriceVerdict? verdict = widget.station.hasOldPrice(widget.fuel)
        ? null
        : window.verdictFor(today);

    return [
      if (_reachesBeyondMonth(history, _now))
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<HistoryPeriod>(
            showSelectedIcon: false,
            segments: [
              for (final period in HistoryPeriod.values)
                ButtonSegment(value: period, label: Text(period.label)),
            ],
            selected: {_period},
            onSelectionChanged: (periods) => _changePeriod(periods.single),
          ),
        ),
      if (verdict != null) _VerdictLine(verdict, average: window.average!),
      Semantics(
        container: true,
        image: true,
        label: _describe(window, today, verdict),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Text(
              _readout(window),
              style: TextStyle(
                fontSize: 13,
                fontWeight: _selected == null ? null : FontWeight.w700,
                color: _selected == null
                    ? context.colors.onSurfaceMuted
                    : context.colors.onSurface,
              ),
            ),
            PriceCurve(
              key: ValueKey(_period),
              window: window,
              selected: _selected,
              onSelected: (instant) => setState(() => _selected = instant),
            ),
            DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 12,
                color: context.colors.onSurfaceMuted,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(DayText.format(window.start)),
                  const Text('aujourd\'hui'),
                ],
              ),
            ),
            const SizedBox(height: 2),
            PriceHistoryStats(window: window, todayPrice: today),
          ],
        ),
      ),
      Text(
        [
          if (!isOnline) 'Hors ligne : seuls les prix déjà vus sont montrés.',
          'Prix vus sur cet appareil, l\'État ne publie pas l\'historique.',
          if (window.hasGaps) 'En pointillé : jours non vus.',
        ].join(' '),
        style: TextStyle(
          fontSize: 12,
          height: 1.4,
          color: context.colors.onSurfaceMuted,
        ),
      ),
    ];
  }

  String _readout(PriceWindow window) {
    final DateTime? selected = _selected;

    if (selected == null) {
      return 'Touche la courbe pour voir le prix d\'un jour';
    }

    final double? price = window.priceAt(selected);

    return '${DayText.format(selected)} : '
        '${price == null ? 'prix non vu' : PriceText.euros(price)}';
  }

  /// Ce que la courbe montre, en toutes lettres pour un lecteur d'écran.
  String _describe(PriceWindow window, double? today, PriceVerdict? verdict) {
    final PriceStep? lowest = window.lowest;
    final PriceStep? highest = window.highest;

    return [
      'Courbe du prix $_ofFuel sur ${_period.label}, '
          'depuis le ${DayText.spoken(window.start)}',
      if (lowest != null)
        'Le plus bas : ${PriceText.euros(lowest.price)}, '
            'le ${DayText.spoken(lowest.from)}',
      if (highest != null)
        'Le plus haut : ${PriceText.euros(highest.price)}, '
            'le ${DayText.spoken(highest.from)}',
      if (today != null) 'Aujourd\'hui : ${PriceText.euros(today)}',
      ?verdict?.label,
    ].join('. ');
  }
}

class _VerdictLine extends StatelessWidget {
  const _VerdictLine(this.verdict, {required this.average});

  final PriceVerdict verdict;
  final double average;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (verdict) {
      PriceVerdict.cheaper => (
        Icons.trending_down_rounded,
        context.colors.success,
      ),
      PriceVerdict.usual => (
        Icons.trending_flat_rounded,
        context.colors.onSurfaceSubtle,
      ),
      PriceVerdict.dearer => (
        Icons.trending_up_rounded,
        context.colors.warning,
      ),
    };

    return Row(
      spacing: 8,
      children: [
        Icon(icon, size: 22, color: color),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: verdict.label,
                  style: TextStyle(fontWeight: FontWeight.w700, color: color),
                ),
                TextSpan(
                  text: ' · moyenne ${PriceText.euros(average)}',
                  style: TextStyle(color: context.colors.onSurfaceMuted),
                ),
              ],
            ),
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 60,
    child: Center(
      child: SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          semanticsLabel: 'Chargement de la courbe des prix',
        ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, {required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Icon(icon, size: 20, color: context.colors.onSurfaceSubtle),
      Expanded(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            color: context.colors.onSurfaceSubtle,
          ),
        ),
      ),
    ],
  );
}
