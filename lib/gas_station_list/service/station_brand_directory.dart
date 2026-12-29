import 'dart:convert';

import 'package:flutter/services.dart';

/// Source des enseignes de stations, que le fichier des prix ne donne pas.
abstract interface class StationBrandDirectory {
  /// L'enseigne de chaque station, par identifiant de l'État.
  Future<Map<String, String>> brandsById();
}

/// Lit les enseignes relevées sur prix-carburants.gouv.fr et livrées avec
/// l'application, dans `assets/official_brands.json`.
///
/// Rapprocher les stations de celles d'OpenStreetMap par la distance donnait
/// parfois le nom de la voisine, donc un prix qui semblait faux. Le relevé se
/// régénère avec `dart run tool/generate_official_brands.dart`.
class AssetStationBrandDirectory implements StationBrandDirectory {
  AssetStationBrandDirectory({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/official_brands.json';

  final AssetBundle _bundle;

  /// Lu et décodé une seule fois : près de 10 000 stations.
  late final Future<Map<String, String>> _all = _load();

  @override
  Future<Map<String, String>> brandsById() => _all;

  Future<Map<String, String>> _load() async {
    final Map<String, dynamic> body = jsonDecode(
      await _bundle.loadString(assetPath),
    );

    return {
      for (final MapEntry(key: brand, value: ids)
          in (body['brands'] as Map<String, dynamic>).entries)
        for (final id in ids as List<dynamic>) '$id': brand,
    };
  }
}

/// Aucune enseigne : les stations retombent sur leur adresse. Sert de repli en
/// test et quand l'enrichissement est désactivé.
class EmptyStationBrandDirectory implements StationBrandDirectory {
  const EmptyStationBrandDirectory();

  @override
  Future<Map<String, String>> brandsById() async => const {};
}
