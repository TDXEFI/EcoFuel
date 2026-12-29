import 'package:flutter/material.dart';

/// Les adresses que l'utilisateur peut garder pour chercher autour d'elles.
enum SavedPlace {
  home(
    label: 'Maison',
    owned: 'ma maison',
    from: 'depuis la maison',
    question: 'Où habites-tu ?',
    icon: Icons.home_rounded,
  ),
  work(
    label: 'Travail',
    owned: 'mon travail',
    from: 'depuis le travail',
    question: 'Où travailles-tu ?',
    icon: Icons.work_rounded,
  );

  const SavedPlace({
    required this.label,
    required this.owned,
    required this.from,
    required this.question,
    required this.icon,
  });

  final String label;

  /// Se lit après « Autour de ».
  final String owned;

  /// Précise d'où part une durée.
  final String from;

  final String question;
  final IconData icon;
}
