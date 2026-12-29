import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/travel_time.dart';
import 'package:ecofuel/place_search/model/place_query.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/place_search/model/station_search.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/place_search/widget/place_suggestions.dart';
import 'package:ecofuel/place_search/widget/place_text_field.dart';
import 'package:ecofuel/place_search/widget/search_option_chips.dart';
import 'package:ecofuel/place_search/widget/search_sheet_parts.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Ouvre la recherche de stations, préremplie avec la recherche en cours.
/// Résout à `null` si l'utilisateur ferme le panneau sans valider.
Future<StationSearch?> showPlaceSearchSheet(
  BuildContext context, {
  required StationSearch initial,
  PlaceSearchService service = const PlaceSearchService(),
}) {
  return showModalBottomSheet<StationSearch>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colors.surface,
    builder: (_) => PlaceSearchSheet(initial: initial, service: service),
  );
}

/// Où chercher, à combien de minutes et pour quel carburant, validés ensemble.
class PlaceSearchSheet extends StatefulWidget {
  const PlaceSearchSheet({
    super.key,
    required this.initial,
    required this.service,
  });

  final StationSearch initial;
  final PlaceSearchService service;

  @override
  State<PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends State<PlaceSearchSheet> {
  late final PlaceQuery _query = PlaceQuery(widget.service)
    ..addListener(() => setState(() {}));

  late SearchPlace? _place = widget.initial.place;
  late TravelTime _travelTime = widget.initial.travelTime;
  late FuelType _fuel = widget.initial.fuel;

  @override
  void dispose() {
    _query.dispose();

    super.dispose();
  }

  /// Retient le lieu et referme les suggestions pour laisser voir le temps de route et
  /// le carburant.
  void _choose(SearchPlace? place) {
    FocusScope.of(context).unfocus();
    _place = place;
    _query.clear();
  }

  void _submit() {
    Navigator.of(
      context,
    ).pop(StationSearch(place: _place, travelTime: _travelTime, fuel: _fuel));
  }

  @override
  Widget build(BuildContext context) {
    final bool isTyping = _query.text.isNotEmpty;

    return Padding(
      // Le clavier ne doit pas masquer les suggestions.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  const Text(
                    'Chercher des stations',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  PlaceTextField(
                    query: _query,
                    hintText: 'Ville ou adresse, ex. Lyon',
                  ),
                ],
              ),
            ),
            Expanded(
              child: isTyping
                  ? PlaceSuggestions(
                      query: _query.text,
                      places: _query.places,
                      isLoading: _query.isLoading,
                      hasFailed: _query.hasFailed,
                      onSelected: _choose,
                    )
                  : _buildOptions(),
            ),
            SearchSubmitBar(onPressed: isTyping ? null : _submit),
          ],
        ),
      ),
    );
  }

  Widget _buildOptions() {
    final SearchPlace? place = _place;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        ChosenPlace(
          place: place,
          onReset: place == null ? null : () => _choose(null),
        ),
        const SizedBox(height: 22),
        SearchOptionChips<TravelTime>(
          title: 'Temps de route maximum',
          values: TravelTime.values,
          labelOf: (travelTime) => travelTime.label,
          selected: _travelTime,
          onSelected: (travelTime) => setState(() => _travelTime = travelTime),
        ),
        const SizedBox(height: 22),
        SearchOptionChips<FuelType>(
          title: 'Carburant',
          values: FuelType.values,
          labelOf: (fuel) => fuel.label,
          selected: _fuel,
          onSelected: (fuel) => setState(() => _fuel = fuel),
        ),
      ],
    );
  }
}
