import 'dart:async';

import 'package:ecofuel/gas_station_list/enum/missing_position_cause.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/missing_position_exception.dart';
import 'package:ecofuel/gas_station_list/service/gas_station_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:flutter/foundation.dart';

/// Les stations autour du centre de recherche, et l'état de leur chargement.
///
/// Le centre est le lieu cherché s'il y en a un, la position de l'utilisateur
/// sinon. Seuls le rayon et ce centre demandent un appel à l'API : carburant,
/// tri et marque se filtrent à l'affichage.
class NearbyStations extends ChangeNotifier {
  NearbyStations(this._service, {this.livePosition});

  /// Position suivie en direct, plus fraîche que celle du chargement.
  final UserCoordinates? Function()? livePosition;

  final GasStationService _service;

  /// Stations telles que renvoyées par l'API.
  List<GasStation> stations = const [];

  /// Position réelle de l'utilisateur, même autour d'un lieu cherché : la
  /// carte y pose son repère et la fiche en part pour l'itinéraire.
  UserCoordinates? userCoordinates;

  /// D'où partent distances et itinéraires : à défaut de position connue, le
  /// lieu cherché.
  UserCoordinates? get origin => userCoordinates ?? place?.coordinates;

  SearchRadius radius = SearchRadius.tenKm;

  /// Lieu cherché à la place de la position de l'utilisateur ; `null` autour
  /// de lui. Le rafraîchissement automatique y reste fixé.
  SearchPlace? place;

  bool isLoading = false;

  String? errorMessage;

  /// Renseignée quand l'échec vient de la position, et non des prix.
  MissingPositionCause? missingPosition;

  /// Heure du dernier chargement réussi.
  DateTime? lastUpdatedAt;

  bool _isDisposed = false;

  /// Numéro du dernier chargement : une réponse plus ancienne, arrivée après,
  /// ne doit pas remplacer celle du lieu choisi entre-temps.
  int _lastLoad = 0;

  /// Charge la position puis les stations.
  ///
  /// Un rafraîchissement [silent] n'affiche ni indicateur ni erreur : il part
  /// tout seul chaque minute, et remplacer la liste par un tourniquet ou un
  /// message d'échec serait pire que garder les dernières données connues.
  Future<void> load({bool silent = false}) async {
    if (silent && isLoading) {
      return;
    }

    // Reposer la question toute seule la ferait bloquer par le navigateur.
    final bool mayLocate =
        !silent ||
        userCoordinates != null ||
        await _service.isPositionGranted();

    if (_isDisposed || silent && (isLoading || !mayLocate && place == null)) {
      return;
    }

    final int current = ++_lastLoad;
    final SearchPlace? target = place;

    if (!silent) {
      isLoading = true;
      errorMessage = null;
      missingPosition = null;
      notifyListeners();
    }

    try {
      // Autour d'un lieu choisi, les prix n'attendent pas la position.
      final UserCoordinates? coordinates = target == null
          ? (await _service.currentCoordinates()).orBetter(
              livePosition?.call() ?? userCoordinates,
            )
          : null;

      if (target != null && mayLocate) {
        unawaited(_locateInBackground());
      }

      final List<GasStation> loaded = await _service.fetchNearbyStations(
        radius: radius,
        coordinates: target?.coordinates ?? coordinates,
      );

      if (current != _lastLoad) {
        return;
      }

      userCoordinates = coordinates ?? userCoordinates;
      stations = loaded;
      lastUpdatedAt = DateTime.now();
      errorMessage = null;
      missingPosition = null;
    } catch (error) {
      // Un échec de fond ne doit rien casser à l'écran : la liste précédente
      // reste affichée jusqu'au prochain passage.
      if (!silent && current == _lastLoad) {
        stations = const [];
        errorMessage = error.toString().replaceFirst('Exception: ', '');
        missingPosition = error is MissingPositionException
            ? error.cause
            : null;
      }
    } finally {
      if (current == _lastLoad) {
        if (!silent) {
          isLoading = false;
        }

        _notify();
      }
    }
  }

  /// Le repère de l'utilisateur se pose dès que sa position arrive ; sans
  /// elle, la recherche autour du lieu choisi reste entière.
  Future<void> _locateInBackground() async {
    try {
      final UserCoordinates fresh = await _service.currentCoordinates();
      userCoordinates = fresh.orBetter(userCoordinates);
      _notify();
    } catch (error) {
      debugPrint('Position indisponible : $error');
    }
  }

  /// Une première position vague a cherché au mauvais endroit : on recharge
  /// dès que le GPS en donne une bonne.
  void correctWith(UserCoordinates position) {
    final UserCoordinates? used = userCoordinates;

    if (place == null &&
        used != null &&
        !used.isPrecise &&
        position.isPrecise) {
      userCoordinates = position;
      load(silent: true);
    }
  }

  /// Change de rayon : la zone de recherche change, on recharge.
  Future<void> changeRadius(SearchRadius newRadius) async {
    if (newRadius == radius) {
      return;
    }

    radius = newRadius;

    await load();
  }

  /// Cherche autour de [newPlace], ou autour de l'utilisateur s'il est nul.
  Future<void> searchAround(SearchPlace? newPlace, {SearchRadius? newRadius}) {
    place = newPlace;
    radius = newRadius ?? radius;

    return load();
  }

  /// Une réponse arrivée après la fermeture de l'écran n'a plus personne à
  /// prévenir.
  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;

    super.dispose();
  }
}
