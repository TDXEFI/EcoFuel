/// Ce qui empêche de connaître la position, et donc ce qu'il faut demander.
enum MissingPositionCause {
  /// Localisation coupée, ou question du téléphone restée sans réponse : la
  /// reposer suffit.
  off('Votre position est introuvable. Activez-la, ou cherchez une ville.'),

  /// Refus enregistré : le téléphone ne reposera plus la question.
  blocked(
    'La position a été refusée. Autorisez-la dans les réglages, ou cherchez '
    'une ville.',
  );

  const MissingPositionCause(this.message);

  final String message;
}
