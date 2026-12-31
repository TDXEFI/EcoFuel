import 'package:ecofuel/favorites/model/price_change.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// « 3 centimes de moins » sur la carte d'une station : la baisse en vert, la
/// hausse dans le gris des informations secondaires.
class PriceChangeNote extends StatelessWidget {
  const PriceChangeNote(this.change, {super.key, this.showFuel = false});

  final PriceChange change;

  /// Nomme le carburant quand ce n'est pas celui du grand prix.
  final bool showFuel;

  @override
  Widget build(BuildContext context) {
    final Color color = change.isDrop
        ? context.colors.success
        : context.colors.onSurfaceMuted;
    final String prefix = showFuel ? '${change.fuel.label} : ' : '';

    return Row(
      spacing: 4,
      children: [
        Icon(
          change.isDrop ? Icons.arrow_downward : Icons.arrow_upward,
          size: 14,
          color: color,
        ),
        Flexible(
          child: Text(
            '$prefix${change.difference}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: change.isDrop ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
