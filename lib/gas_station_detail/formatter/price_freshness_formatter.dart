/// Dit depuis quand le prix affiché n'a pas changé. La date est celle de la
/// station, qui ne déclare que ses changements : au-delà d'un jour, « relevé »
/// laisserait croire à un retard de l'application.
abstract final class PriceFreshnessFormatter {
  static String format(DateTime updatedAt, {required DateTime now}) {
    final elapsed = now.difference(updatedAt);

    // Une horloge de téléphone en avance sur le serveur donnerait un relevé
    // « dans le futur » : il est alors tout frais.
    if (elapsed.inMinutes < 1) {
      return 'Relevé à l\'instant';
    }

    if (elapsed.inHours < 1) {
      return 'Relevé il y a ${elapsed.inMinutes} min';
    }

    if (elapsed.inDays < 1) {
      return 'Relevé il y a ${elapsed.inHours} h';
    }

    final days = elapsed.inDays;

    return 'Prix inchangé depuis $days jour${days > 1 ? 's' : ''}';
  }
}
