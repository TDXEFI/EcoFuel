import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

class FreshnessNote extends StatelessWidget {
  const FreshnessNote({
    super.key,
    required this.text,
    this.check,
    this.isOld = false,
  });

  final String text;

  /// Heure du dernier contrôle par l'application, sur une seconde ligne.
  final String? check;

  /// Un prix ancien est signalé : il faut le vérifier avant de se déplacer.
  final bool isOld;

  @override
  Widget build(BuildContext context) {
    final Color color = isOld
        ? context.colors.warning
        : context.colors.onSurfaceSubtle;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(
            isOld ? Icons.warning_amber_rounded : Icons.schedule,
            size: 16,
            color: color,
          ),
          Expanded(
            child: Text(
              [
                isOld ? '$text. Prix ancien, à vérifier.' : text,
                ?check,
              ].join('\n'),
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: isOld ? FontWeight.w600 : null,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
