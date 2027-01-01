/// Dit depuis quand le prix affiché n'a pas changé. La date est celle de la
/// station, pas celle du dernier chargement : le texte le dit, sans quoi « il y a
/// 19 h » passerait pour un retard de l'application.
abstract final class PriceFreshnessFormatter {
  static String format(DateTime updatedAt, {required DateTime now}) {
    final elapsed = now.difference(updatedAt);

    // Une horloge de téléphone en avance sur le serveur donnerait un relevé
    // « dans le futur » : il est alors tout frais.
    if (elapsed.inMinutes < 1) {
      return 'Prix déclaré par la station à l\'instant';
    }

    if (elapsed.inHours < 1) {
      return 'Prix déclaré par la station il y a ${elapsed.inMinutes} min';
    }

    if (elapsed.inDays < 1) {
      return 'Prix déclaré par la station il y a ${elapsed.inHours} h';
    }

    final days = elapsed.inDays;

    return 'Prix inchangé depuis $days jour${days > 1 ? 's' : ''}';
  }

  /// Heure à laquelle l'application a lu les prix pour la dernière fois.
  static String formatCheck(DateTime checkedAt) {
    final String minute = checkedAt.minute.toString().padLeft(2, '0');

    return 'Vérifié par EcoFuel à ${checkedAt.hour}:$minute';
  }
}
