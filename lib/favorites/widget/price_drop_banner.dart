import 'package:ecofuel/favorites/model/price_change.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Annonce la plus forte baisse des favoris, et combien d'autres suivent.
class PriceDropBanner extends StatelessWidget {
  const PriceDropBanner({
    super.key,
    required this.drops,
    required this.onTap,
    required this.onClose,
  });

  /// La plus forte d'abord, jamais vide.
  final List<PriceChange> drops;

  /// Ouvre les favoris.
  final VoidCallback onTap;
  final VoidCallback onClose;

  String get _title {
    final PriceChange first = drops.first;

    return '${GasStationCard.titleFor(first.station)} ${first.station.city} : '
        '${first.sentence}';
  }

  String? get _others => switch (drops.length - 1) {
    0 => null,
    1 => 'Et 1 autre baisse dans tes favoris',
    final int count => 'Et $count autres baisses dans tes favoris',
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: context.colors.success, width: 4),
            bottom: BorderSide(color: context.colors.outline),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                button: true,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                    child: Row(
                      spacing: 10,
                      children: [
                        Icon(
                          Icons.trending_down_rounded,
                          color: context.colors.success,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                _title,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.3,
                                  fontWeight: FontWeight.w700,
                                  color: context.colors.onSurface,
                                ),
                              ),
                              if (_others case final String others)
                                Text(
                                  others,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: context.colors.onSurfaceSubtle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onClose,
              tooltip: 'Fermer l\'annonce',
              icon: Icon(Icons.close, color: context.colors.onSurfaceSubtle),
            ),
          ],
        ),
      ),
    );
  }
}
