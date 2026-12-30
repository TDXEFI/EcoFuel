import 'package:ecofuel/gas_station_list/enum/missing_position_cause.dart';
import 'package:ecofuel/gas_station_list/widget/message_state.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Demande d'activer la position, au lieu d'annoncer une panne.
class MissingPositionState extends StatelessWidget {
  const MissingPositionState({
    super.key,
    required this.cause,
    required this.onActivate,
    required this.onSearchPlace,
    this.actions = const [],
  });

  final MissingPositionCause cause;
  final VoidCallback onActivate;
  final VoidCallback onSearchPlace;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final bool isBlocked = cause == MissingPositionCause.blocked;

    return MessageState(
      icon: Icons.location_off_outlined,
      iconColor: context.colors.primary,
      title: isBlocked ? 'Autorisez votre position' : 'Activez votre position',
      message: isBlocked
          ? 'EcoFuel n\'a pas le droit de l\'utiliser pour trouver les '
                'stations autour de vous.'
          : 'EcoFuel en a besoin pour trouver les stations autour de vous.',
      retryIcon: Icons.my_location,
      retryLabel: isBlocked ? 'C\'est fait' : 'Activer ma position',
      onRetry: onActivate,
      hint: _Steps(
        title: isBlocked ? 'Comment faire' : 'Rien ne s\'affiche ?',
        steps: isBlocked ? _allowSteps : _switchOnSteps,
      ),
      onSearchPlace: onSearchPlace,
      actions: actions,
    );
  }

  static List<String> get _switchOnSteps => switch (defaultTargetPlatform) {
    TargetPlatform.android => const [
      'Faites glisser le haut de l\'écran vers le bas.',
      'Touchez « Localisation » ou « Position ».',
      'Revenez ici : les stations s\'affichent.',
    ],
    TargetPlatform.iOS => const [
      'Ouvrez Réglages, puis « Confidentialité et sécurité ».',
      'Activez « Service de localisation ».',
      'Revenez ici et touchez « Activer ma position ».',
    ],
    _ => const [
      'Activez la localisation dans les réglages de l\'ordinateur.',
      'Revenez ici et touchez « Activer ma position ».',
    ],
  };

  static List<String> get _allowSteps => switch (defaultTargetPlatform) {
    TargetPlatform.android => const [
      'Dans Chrome : touchez l\'icône à gauche de l\'adresse, puis '
          '« Autorisations » et « Position ».',
      'Dans l\'appli installée : gardez le doigt sur l\'icône EcoFuel, puis '
          '« Infos sur l\'appli » et « Autorisations ».',
      'Autorisez la position, puis revenez ici.',
    ],
    TargetPlatform.iOS => const [
      'Ouvrez Réglages, « Confidentialité et sécurité », puis « Service de '
          'localisation ».',
      'Choisissez votre navigateur, puis « Lorsque l\'app est active ».',
      'Revenez ici et touchez « C\'est fait ».',
    ],
    _ => const [
      'Cliquez sur l\'icône à gauche de l\'adresse du site.',
      'Autorisez la position, puis cliquez sur « C\'est fait ».',
    ],
  };
}

class _Steps extends StatelessWidget {
  const _Steps({required this.title, required this.steps});

  final String title;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final (index, step) in steps.indexed) ...[
            const SizedBox(height: 6),
            Text('${index + 1}. $step'),
          ],
        ],
      ),
    );
  }
}
