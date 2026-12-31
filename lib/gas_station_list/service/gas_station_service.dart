import 'dart:convert';
import 'dart:math';

import 'package:ecofuel/gas_station_list/enum/missing_position_cause.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/road_distance_source.dart';
import 'package:ecofuel/gas_station_list/service/station_brand_directory.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/trip/model/trip_corridor.dart';
import 'package:ecofuel/trip/model/trip_route.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class GasStationService {
  /// Les dépendances n'existent que pour être remplaçables : un
  /// [FixedUserLocator] fige la position, et sans source d'enseignes les
  /// stations s'affichent par leur adresse. L'application branche le relevé
  /// embarqué, [AssetStationBrandDirectory].
  const GasStationService([
    this._locator = const GeolocatorUserLocator(),
    this._brands = const EmptyStationBrandDirectory(),
    this._roads = const NoRoadDistances(),
  ]);

  final UserLocator _locator;
  final StationBrandDirectory _brands;
  final RoadDistanceSource _roads;

  static const String _baseUrl =
      'https://data.economie.gouv.fr/api/explore/v2.1/'
      'catalog/datasets/'
      'prix-des-carburants-en-france-flux-instantane-v2/'
      'records';

  /// Le plus que l'API accepte de renvoyer en une fois.
  static const int _pageSize = 100;

  /// Garde-fou : mille stations couvrent cinquante kilomètres autour de Paris.
  static const int _maxPages = 10;

  Future<UserCoordinates> currentCoordinates() {
    return _locator.currentCoordinates();
  }

  Future<bool> isPositionGranted() => _locator.isGranted();

  Future<bool> openPositionSettings(MissingPositionCause cause) =>
      _locator.openSettings(cause);

  Stream<UserCoordinates> watchCoordinates() => _locator.watch();

  /// Les stations à moins de [radius] à vol d'oiseau, la plus proche d'abord.
  ///
  /// [coordinates] permet à la carte de chercher ailleurs qu'à la position de
  /// l'utilisateur ; sans lui, le GPS fait foi.
  Future<List<GasStation>> fetchNearbyStations({
    required SearchRadius radius,
    UserCoordinates? coordinates,
  }) async {
    final center = coordinates ?? await _locator.currentCoordinates();
    final List<dynamic> items = await _fetchAll(
      (offset) =>
          _buildUri(center: center, radiusInKm: radius.inKm, offset: offset),
    );

    return _roads.measure(center, _toGasStations(items, await _brandsById()));
  }

  /// Toutes les stations de la zone : une seule page en oublierait, et avec
  /// elles peut-être la moins chère.
  static Future<List<dynamic>> _fetchAll(Uri Function(int offset) uriAt) async {
    final _StationPage first = await _fetchPage(uriAt(0));
    final int pages = min((first.total / _pageSize).ceil(), _maxPages);

    final List<_StationPage> others = await Future.wait([
      for (int page = 1; page < pages; page++)
        _fetchPage(uriAt(page * _pageSize)),
    ]);

    return [...first.items, for (final page in others) ...page.items];
  }

  /// Les stations au bord de [route]. Leur distance est le kilomètre du trajet
  /// où l'on passe devant.
  Future<List<GasStation>> fetchStationsAlong(TripRoute route) async {
    final List<List<dynamic>> found = await Future.wait([
      for (final condition in TripCorridor.conditionsFor(route))
        _fetchAll(
          (offset) => Uri.parse(_baseUrl).replace(
            queryParameters: {
              'where': condition,
              'order_by': 'id',
              'limit': '$_pageSize',
              'offset': '$offset',
            },
          ),
        ),
    ]);
    final Map<String, GasStation> stations = {
      for (final station in _toGasStations([
        for (final items in found) ...items,
      ], await _brandsById()))
        station.id: station,
    };

    return [
      for (final station in stations.values)
        if (route.locate(station.latitude, station.longitude)
            case (:final double offsetInKm, :final double atKm)
            when offsetInKm <= TripCorridor.widthInKm)
          station.withRoadDistance(atKm),
    ];
  }

  static Future<_StationPage> _fetchPage(Uri uri) async {
    final http.Response response = await http.get(uri);

    if (response.statusCode != 200) {
      debugPrint(response.body);

      throw Exception('Erreur API : ${response.statusCode}');
    }

    final Map<String, dynamic> body = jsonDecode(response.body);

    return (
      items: body['results'] as List<dynamic>? ?? const [],
      total: (body['total_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Les stations [ids], où qu'elles soient : l'écran des favoris montre leur
  /// prix même hors de la zone de recherche. Les distances partent de [from].
  Future<List<GasStation>> fetchStationsByIds(
    Set<String> ids, {
    required UserCoordinates from,
  }) async {
    final String? condition = _conditionFor(ids);

    if (condition == null) {
      return const [];
    }

    final point = "geom'POINT(${from.longitude} ${from.latitude})'";
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'where': condition,
        'select': '*, distance(geom,$point) as distance_m',
        'limit': '$_pageSize',
      },
    );

    final _StationPage page = await _fetchPage(uri);

    return _roads.measure(
      from,
      _toGasStations(page.items, await _brandsById()),
    );
  }

  /// Les prix du moment des stations [ids], sans position ni distance : de quoi
  /// surveiller les favoris avant même que l'appareil se soit situé.
  Future<List<GasStation>> fetchPricesOf(Set<String> ids) async {
    final String? condition = _conditionFor(ids);

    if (condition == null) {
      return const [];
    }

    final _StationPage page = await _fetchPage(
      Uri.parse(
        _baseUrl,
      ).replace(queryParameters: {'where': condition, 'limit': '$_pageSize'}),
    );

    return _toGasStations(page.items, await _brandsById());
  }

  /// Les identifiants de l'État sont numériques : n'en laisser passer aucun
  /// autre empêche de détourner la requête. `null` s'il n'en reste pas.
  static String? _conditionFor(Set<String> ids) {
    final Iterable<String> numericIds = ids.where(
      (id) => RegExp(r'^\d+$').hasMatch(id),
    );

    return numericIds.isEmpty ? null : 'id in (${numericIds.join(',')})';
  }

  /// L'enseigne est un enrichissement : son indisponibilité ne doit jamais
  /// priver l'utilisateur des prix, les stations retombent alors sur leur
  /// adresse.
  Future<Map<String, String>> _brandsById() async {
    try {
      return await _brands.brandsById();
    } catch (error) {
      debugPrint('Enseignes indisponibles : $error');

      return const {};
    }
  }

  /// `nonNulls` écarte les enregistrements sans géométrie, que le modèle
  /// refuse de construire plutôt que de leur inventer une position.
  static List<GasStation> _toGasStations(
    List<dynamic> items,
    Map<String, String> brands,
  ) => items
      .map((item) => GasStation.fromJson(item as Map<String, dynamic>))
      .nonNulls
      .map((station) => station.withBrand(brands[station.id]))
      .toList();

  Uri _buildUri({
    required UserCoordinates center,
    required int radiusInKm,
    required int offset,
  }) {
    final point = "geom'POINT(${center.longitude} ${center.latitude})'";

    return Uri.parse(_baseUrl).replace(
      queryParameters: {
        'where': 'within_distance(geom,$point,${radiusInKm}km)',
        'select': '*, distance(geom,$point) as distance_m',
        // Sans ordre fixe, deux pages pourraient se recouvrir.
        'order_by': 'distance(geom,$point), id',
        'limit': '$_pageSize',
        'offset': '$offset',
      },
    );
  }
}

typedef _StationPage = ({List<dynamic> items, int total});
