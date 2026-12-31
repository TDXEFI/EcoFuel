import 'package:ecofuel/gas_station_list/formatter/price_text.dart';
import 'package:ecofuel/price_history/formatter/day_text.dart';
import 'package:ecofuel/price_history/model/price_window.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Le plus bas, le plus haut et aujourd'hui, côte à côte.
class PriceHistoryStats extends StatelessWidget {
  const PriceHistoryStats({
    super.key,
    required this.window,
    required this.todayPrice,
  });

  final PriceWindow window;

  /// `null` quand la station n'a pas de prix en ce moment.
  final double? todayPrice;

  static String _dayOf(PriceStep? step) =>
      step == null ? '' : DayText.format(step.from);

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      _Stat(
        label: 'Le plus bas',
        price: window.lowest?.price,
        detail: _dayOf(window.lowest),
      ),
      _Stat(
        label: 'Le plus haut',
        price: window.highest?.price,
        detail: _dayOf(window.highest),
      ),
      _Stat(label: 'Aujourd\'hui', price: todayPrice, detail: ''),
    ],
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.price, required this.detail});

  final String label;
  final double? price;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final TextStyle small = TextStyle(
      fontSize: 12,
      color: context.colors.onSurfaceMuted,
    );
    final double? price = this.price;

    return Expanded(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(label, style: small),
            Text(
              price == null ? '—' : PriceText.euros(price),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: context.colors.onSurface,
              ),
            ),
            if (detail.isNotEmpty) Text(detail, style: small),
          ],
        ),
      ),
    );
  }
}
