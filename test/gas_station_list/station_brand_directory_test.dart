import 'dart:convert';

import 'package:ecofuel/gas_station_list/service/station_brand_directory.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('range les enseignes par identifiant de station', () async {
    final bundle = _FakeAssetBundle(
      '{"brands": {"Leclerc": [69730002, 69140006], "ENI": [69250008]}}',
    );
    final brands = await AssetStationBrandDirectory(bundle: bundle)
        .brandsById();

    expect(brands, {
      '69730002': 'Leclerc',
      '69140006': 'Leclerc',
      '69250008': 'ENI',
    });
  });

  // L'application livre le relevé : un fichier absent ou vide priverait
  // en silence toutes les stations de leur nom.
  test(
    'livre un relevé couvrant la France, sans confondre deux voisines',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      final brands = await AssetStationBrandDirectory().brandsById();

      expect(brands.length, greaterThan(9000));
      // Le rapprochement par la distance les donnait à Auchan et TotalEnergies.
      expect(brands['1600004'], 'Intermarché');
      expect(brands['69410006'], 'ENI');
    },
  );
}

/// Sert un contenu fixe à la place du fichier livré avec l'application.
class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this._content);

  final String _content;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(utf8.encode(_content));

  @override
  Future<String> loadString(String key, {bool cache = true}) async => _content;
}
