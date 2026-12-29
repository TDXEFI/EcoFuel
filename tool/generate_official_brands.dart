// Régénère assets/official_brands.json : la marque de chaque station, lue sur
// sa fiche du site de l'État, dont le fichier de prix ne la donne pas.
//
//   dart run tool/generate_official_brands.dart
//
// Une dizaine de minutes : les fiches se lisent une à une, sans presser le
// site. Rien n'est écrit si trop de fiches manquent.

import 'dart:convert';
import 'dart:io';

const String _idsUrl =
    'https://data.economie.gouv.fr/api/explore/v2.1/catalog/datasets/'
    'prix-des-carburants-en-france-flux-instantane-v2/exports/json?select=id';
const String _stationUrl = 'https://www.prix-carburants.gouv.fr/station/';
const String _outputPath = 'assets/official_brands.json';
const int _readers = 6;
const int _attempts = 3;

/// L'adresse nomme mieux ces stations.
const String _noBrand = 'Indépendant sans enseigne';

final RegExp _brand = RegExp(r'Marque\s*:\s*</strong>\s*([^<]*)<');

Future<void> main() async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20)
    ..maxConnectionsPerHost = _readers;

  final List<dynamic> rows = jsonDecode(await _read(client, _idsUrl));
  final List<int> ids = [for (final row in rows) row['id'] as int]..sort();
  final Map<String, List<int>> idsByBrand = {};
  final List<int> waiting = [...ids];
  int unread = 0;
  int done = 0;

  Future<void> reader() async {
    while (waiting.isNotEmpty) {
      final int id = waiting.removeLast();

      try {
        final String page = await _read(client, '$_stationUrl$id');
        final String brand = _plain(_brand.firstMatch(page)?.group(1) ?? '');

        if (brand.isNotEmpty && brand != _noBrand) {
          idsByBrand.putIfAbsent(brand, () => []).add(id);
        }
      } catch (error) {
        unread++;
        stderr.writeln('$id : $error');
      }

      if (++done % 500 == 0) {
        stdout.writeln('$done / ${ids.length}');
      }
    }
  }

  await Future.wait([for (int i = 0; i < _readers; i++) reader()]);
  client.close();
  stdout.writeln('${ids.length} stations, $unread illisibles');

  if (unread > ids.length / 100) {
    stderr.writeln('Trop de fiches illisibles : fichier inchangé.');
    exitCode = 1;

    return;
  }

  final List<String> brands = idsByBrand.keys.toList()..sort();

  File(_outputPath).writeAsStringSync(
    jsonEncode({
      'source': 'prix-carburants.gouv.fr, licence etalab-2.0',
      'generatedAt': DateTime.now().toIso8601String().substring(0, 10),
      'brands': {for (final brand in brands) brand: idsByBrand[brand]!..sort()},
    }),
  );
}

Future<String> _read(HttpClient client, String url) async {
  for (int attempt = 1; ; attempt++) {
    try {
      final HttpClientRequest request = await client.getUrl(Uri.parse(url));
      final HttpClientResponse response = await request.close();
      final String body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw HttpException('réponse ${response.statusCode}');
      }

      return body;
    } catch (_) {
      if (attempt == _attempts) {
        rethrow;
      }

      await Future<void>.delayed(Duration(seconds: 2 * attempt));
    }
  }
}

String _plain(String html) => html
    .replaceAll('&#039;', "'")
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&nbsp;', ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
