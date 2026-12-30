import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/gas_station_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/trip/model/trip_route.dart';
import 'package:ecofuel/trip/service/trip_service.dart';
import 'package:flutter/foundation.dart';

enum TripFailure {
  position('Position introuvable : choisis une adresse de départ.'),
  route('Impossible de calculer ce trajet. Il doit être en France.'),
  prices('Les prix ne répondent pas. Réessaie dans un instant.');

  const TripFailure(this.message);

  final String message;
}

/// Un départ, une arrivée, et les stations trouvées au bord de la route.
class TripSearch extends ChangeNotifier {
  TripSearch({
    required this.stationService,
    required this.tripService,
    required this.locate,
  });

  final GasStationService stationService;
  final TripService tripService;
  final Future<UserCoordinates> Function() locate;

  /// `null` : on part de sa position.
  SearchPlace? start;
  SearchPlace? end;

  TripRoute? route;
  List<GasStation> stations = const [];
  TripFailure? failure;
  bool isLoading = false;

  int _lastRequest = 0;
  bool _isDisposed = false;

  void leaveFrom(SearchPlace? place) {
    start = place;
    search();
  }

  void goTo(SearchPlace place) {
    end = place;
    search();
  }

  /// Une réponse à un trajet changé entre-temps est ignorée.
  Future<void> search() async {
    final SearchPlace? end = this.end;
    final int request = ++_lastRequest;
    route = null;
    stations = const [];
    failure = null;
    isLoading = end != null;
    _notify();

    if (end == null) {
      return;
    }

    TripFailure step = TripFailure.position;

    try {
      final UserCoordinates from = start?.coordinates ?? await locate();
      step = TripFailure.route;
      final TripRoute found = await tripService.fetchRoute(
        from,
        end.coordinates,
      );
      step = TripFailure.prices;
      final List<GasStation> along = await stationService.fetchStationsAlong(
        found,
      );

      if (request == _lastRequest) {
        route = found;
        stations = along;
      }
    } catch (error) {
      debugPrint('Trajet : $error');

      if (request == _lastRequest) {
        failure = step;
      }
    }

    if (request == _lastRequest) {
      isLoading = false;
      _notify();
    }
  }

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
