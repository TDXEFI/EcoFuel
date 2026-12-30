import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

class MessageState extends StatelessWidget {
  const MessageState({
    super.key,
    required this.icon,
    required this.message,
    required this.onRetry,
    this.iconColor,
    this.title,
    this.hint,
    this.retryIcon = Icons.refresh,
    this.retryLabel = 'Réessayer',
    this.onSearchPlace,
    this.actions = const [],
  });

  final IconData icon;
  final String message;
  final VoidCallback onRetry;
  final Color? iconColor;
  final String? title;
  final IconData retryIcon;
  final String retryLabel;

  /// Que faire si le bouton principal ne suffit pas.
  final Widget? hint;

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
          if (title case final String title) ...[
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: Icon(retryIcon),
            label: Text(retryLabel),
          ),
          if (hint case final Widget hint) ...[
            const SizedBox(height: 16),
            hint,
            const SizedBox(height: 6),
          ],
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

    return Center(child: SingleChildScrollView(child: content));
  }
}
