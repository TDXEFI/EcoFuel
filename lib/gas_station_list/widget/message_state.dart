import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

class MessageState extends StatelessWidget {
  const MessageState({
    super.key,
    required this.icon,
    required this.message,
    required this.onRetry,
    this.iconColor,
    this.onSearchPlace,
    this.actions = const [],
  });

  final IconData icon;
  final String message;
  final VoidCallback onRetry;
  final Color? iconColor;

  /// Propose de chercher une ville : la seule issue quand la position manque.
  final VoidCallback? onSearchPlace;

  /// Autres issues proposées, comme la maison ou le travail.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 55,
            color: iconColor ?? context.colors.onSurfaceMuted,
          ),
          const SizedBox(height: 15),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
          for (final action in actions) ...[const SizedBox(height: 10), action],
          if (onSearchPlace != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onSearchPlace,
              icon: const Icon(Icons.search),
              label: const Text('Chercher une ville'),
            ),
          ],
        ],
      ),
    );

    return Center(child: content);
  }
}
