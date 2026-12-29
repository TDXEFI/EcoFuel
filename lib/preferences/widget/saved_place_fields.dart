import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/place_search/widget/place_picker_sheet.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Maison et travail : une ligne chacun, à remplir ou à laisser vide.
class SavedPlaceFields extends StatelessWidget {
  const SavedPlaceFields({
    super.key,
    required this.places,
    required this.onChanged,
    required this.service,
  });

  final Map<SavedPlace, SearchPlace> places;
  final ValueChanged<Map<SavedPlace, SearchPlace>> onChanged;
  final PlaceSearchService service;

  Future<void> _pick(BuildContext context, SavedPlace kind) async {
    final SearchPlace? picked = await showPlacePickerSheet(
      context,
      title: kind.question,
      service: service,
    );

    if (picked != null) {
      onChanged({...places, kind: picked});
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      for (final kind in SavedPlace.values)
        _PlaceField(
          kind: kind,
          place: places[kind],
          onTap: () => _pick(context, kind),
          onCleared: () => onChanged({...places}..remove(kind)),
        ),
    ],
  );
}

class _PlaceField extends StatelessWidget {
  const _PlaceField({
    required this.kind,
    required this.place,
    required this.onTap,
    required this.onCleared,
  });

  final SavedPlace kind;
  final SearchPlace? place;
  final VoidCallback onTap;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    final SearchPlace? place = this.place;

    return Material(
      color: context.colors.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.only(left: 14, right: 6),
        leading: Icon(kind.icon, color: context.colors.primary),
        title: Text(
          kind.label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.colors.onSurface,
          ),
        ),
        subtitle: Text(
          place?.name ?? 'Ajouter une adresse',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: context.colors.onSurfaceMuted),
        ),
        trailing: place == null
            ? const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(Icons.add),
              )
            : IconButton(
                onPressed: onCleared,
                tooltip: 'Effacer : ${kind.label}',
                icon: const Icon(Icons.close, size: 20),
              ),
      ),
    );
  }
}
