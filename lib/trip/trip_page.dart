import 'package:ecofuel/gas_station_detail/gas_station_detail_page.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/gas_station_service.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/place_search/widget/place_picker_sheet.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:ecofuel/trip/model/trip_search.dart';
import 'package:ecofuel/trip/service/trip_service.dart';
import 'package:ecofuel/trip/widget/trip_header.dart';
import 'package:ecofuel/trip/widget/trip_results.dart';
import 'package:flutter/material.dart';

/// Où faire le plein en chemin : les stations au bord d'une route.
class TripPage extends StatefulWidget {
  const TripPage({
    super.key,
    required this.service,
    required this.fuel,
    required this.locate,
    this.places = const {},
    this.car = const Car(),
    this.placeSearch = const PlaceSearchService(),
    this.tripService = const TripService(),
  });

  final GasStationService service;
  final FuelType fuel;
  final Future<UserCoordinates> Function() locate;
  final Map<SavedPlace, SearchPlace> places;
  final Car car;
  final PlaceSearchService placeSearch;
  final TripService tripService;

  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  late final TripSearch _search = TripSearch(
    stationService: widget.service,
    tripService: widget.tripService,
    locate: widget.locate,
  );

  late FuelType _fuel = widget.fuel;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pick(String title, ValueChanged<SearchPlace> onPicked) async {
    final SearchPlace? place = await showPlacePickerSheet(
      context,
      title: title,
      service: widget.placeSearch,
    );

    if (place != null && mounted) {
      onPicked(place);
    }
  }

  /// Sans la consommation : la station est sur la route, y aller ne coûte pas
  /// un aller-retour.
  void _openDetail(GasStation station) => GasStationDetailPage.open(
    context,
    station: station,
    fuel: _fuel,
    radius: SearchRadius.tenKm,
    userCoordinates: null,
    locate: widget.locate,
    car: Car(tankInLitres: widget.car.tankInLitres),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.background,
    body: SafeArea(
      child: ListenableBuilder(
        listenable: _search,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TripHeader(
              start: _search.start,
              end: _search.end,
              fuel: _fuel,
              places: widget.places,
              onStartTap: () => _pick('D\'où pars-tu ?', _search.leaveFrom),
              onStartCleared: () => _search.leaveFrom(null),
              onEndTap: () => _pick('Où vas-tu ?', _search.goTo),
              onPlaceTap: _search.goTo,
              onFuelChanged: (fuel) => setState(() => _fuel = fuel),
            ),
            Expanded(
              child: TripResults(
                search: _search,
                fuel: _fuel,
                car: widget.car,
                onStationTap: _openDetail,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
