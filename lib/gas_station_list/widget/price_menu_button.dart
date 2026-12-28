import 'package:ecofuel/gas_station_list/model/price_filter.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ouvre, sous [child], les prix maximums possibles dans la zone, avec le
/// nombre de stations de chacun. « Tous les prix » enlève le filtre.
class PriceMenuButton extends StatelessWidget {
  const PriceMenuButton({super.key, required this.choice, required this.child});

  /// Le menu ne transporte pas de valeur nulle : zéro vaut « tous les prix ».
  static const int _all = 0;

  final PriceFilterChoice choice;
  final Widget child;

  /// Ce que la pastille affiche.
  static String labelOf(PriceFilterChoice choice) => switch (choice.selected) {
    null => PriceFilter.allPrices,
    final int cents => 'Moins de ${PriceFilter.format(cents)}',
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Prix : ${labelOf(choice)}',
      child: PopupMenuButton<int>(
        initialValue: choice.selected ?? _all,
        onSelected: (cents) => choice.onChanged(cents == _all ? null : cents),
        tooltip: 'Choisir un prix maximum',
        position: PopupMenuPosition.under,
        padding: EdgeInsets.zero,
        itemBuilder: (context) => [
          _item(context, _all, PriceFilter.allPrices, choice.total),
          const PopupMenuDivider(),
          for (final limit in choice.limits)
            _item(
              context,
              limit.cents,
              'Moins de ${PriceFilter.format(limit.cents)}',
              limit.count,
            ),
        ],
        child: child,
      ),
    );
  }

  PopupMenuItem<int> _item(
    BuildContext context,
    int cents,
    String label,
    int count,
  ) {
    final bool isSelected = cents == (choice.selected ?? _all);

    return PopupMenuItem<int>(
      value: cents,
      child: Row(
        spacing: 10,
        children: [
          SizedBox(
            width: 20,
            child: isSelected
                ? Icon(Icons.check, size: 18, color: context.colors.primary)
                : null,
          ),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            '$count',
            style: GoogleFonts.ibmPlexMono(
              fontSize: 12,
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}
