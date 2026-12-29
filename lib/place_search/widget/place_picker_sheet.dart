import 'package:ecofuel/place_search/model/place_query.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/place_search/widget/place_suggestions.dart';
import 'package:ecofuel/place_search/widget/place_text_field.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Fait choisir une adresse ; résout à `null` si le panneau est refermé.
Future<SearchPlace?> showPlacePickerSheet(
  BuildContext context, {
  required String title,
  PlaceSearchService service = const PlaceSearchService(),
}) => showModalBottomSheet<SearchPlace>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: context.colors.surface,
  builder: (_) => PlacePickerSheet(title: title, service: service),
);

class PlacePickerSheet extends StatefulWidget {
  const PlacePickerSheet({
    super.key,
    required this.title,
    required this.service,
  });

  final String title;
  final PlaceSearchService service;

  @override
  State<PlacePickerSheet> createState() => _PlacePickerSheetState();
}

class _PlacePickerSheetState extends State<PlacePickerSheet> {
  late final PlaceQuery _query = PlaceQuery(widget.service);

  @override
  void dispose() {
    _query.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: ListenableBuilder(
        listenable: _query,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  PlaceTextField(
                    query: _query,
                    hintText: 'Numéro, rue et ville',
                    autofocus: true,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PlaceSuggestions(
                query: _query.text,
                places: _query.places,
                isLoading: _query.isLoading,
                hasFailed: _query.hasFailed,
                onSelected: (place) => Navigator.of(context).pop(place),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
