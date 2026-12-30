import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/place_search/service/place_search_service.dart';
import 'package:ecofuel/place_search/widget/search_option_chips.dart';
import 'package:ecofuel/place_search/widget/search_sheet_parts.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/preferences/model/user_preferences.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/preferences/widget/car_fields.dart';
import 'package:ecofuel/preferences/widget/fuel_choice.dart';
import 'package:ecofuel/preferences/widget/saved_place_fields.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Carburants, rayon et adresses, demandés à la première ouverture et
/// modifiables ensuite depuis la carte.
class PreferencesPage extends StatefulWidget {
  const PreferencesPage({
    super.key,
    required this.onSaved,
    this.initial,
    this.placeSearch = const PlaceSearchService(),
  });

  /// `null` à la première ouverture.
  final UserPreferences? initial;

  final ValueChanged<UserPreferences> onSaved;

  final PlaceSearchService placeSearch;

  /// Ouvre les réglages ; résout à `null` si l'utilisateur revient en arrière.
  static Future<UserPreferences?> open(
    BuildContext context, {
    required UserPreferences initial,
    PlaceSearchService placeSearch = const PlaceSearchService(),
  }) {
    return Navigator.of(context).push<UserPreferences>(
      MaterialPageRoute(
        builder: (context) => PreferencesPage(
          initial: initial,
          placeSearch: placeSearch,
          onSaved: (preferences) => Navigator.of(context).pop(preferences),
        ),
      ),
    );
  }

  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  late List<FuelType> _fuels = [
    ?widget.initial?.fuel,
    ?widget.initial?.secondFuel,
  ];

  late SearchRadius _radius = widget.initial?.radius ?? SearchRadius.tenKm;

  late Map<SavedPlace, SearchPlace> _places = {...?widget.initial?.places};

  late Car _car = widget.initial?.car ?? const Car();

  bool get _isFirstOpening => widget.initial == null;

  void _submit() {
    widget.onSaved(
      UserPreferences(
        fuel: _fuels.first,
        secondFuel: _fuels.elementAtOrNull(1),
        radius: _radius,
        places: _places,
        car: _car,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surface,
      appBar: _isFirstOpening
          ? null
          : AppBar(backgroundColor: context.colors.surface),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                children: [
                  Text(
                    _isFirstOpening ? 'Bienvenue sur EcoFuel' : 'Mes réglages',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: context.colors.onSurface,
                    ),
                  ),
                  if (_isFirstOpening)
                    const _Hint(
                      'Quelques questions, et on ne te les repose plus.',
                    ),
                  const SizedBox(height: 28),
                  const _SectionTitle('Quel carburant ?'),
                  const _Hint(
                    'Un ou deux. Les stations sont classées au prix du premier.',
                  ),
                  const SizedBox(height: 10),
                  FuelChoice(
                    selected: _fuels,
                    onChanged: (fuels) => setState(() => _fuels = fuels),
                  ),
                  const SizedBox(height: 28),
                  SearchOptionChips<SearchRadius>(
                    title: 'Dans quel rayon autour de toi ?',
                    values: SearchRadius.values,
                    labelOf: (radius) => radius.label,
                    selected: _radius,
                    onSelected: (radius) => setState(() => _radius = radius),
                  ),
                  const _Hint(
                    'À vol d\'oiseau : par la route, c\'est un peu plus long.',
                  ),
                  const SizedBox(height: 28),
                  const _SectionTitle('Ta maison, ton travail ?'),
                  const _Hint(
                    'Si tu veux : tu verras les stations autour, même sans y '
                    'être. Les adresses sont gardées sur ton téléphone.',
                  ),
                  const SizedBox(height: 10),
                  SavedPlaceFields(
                    places: _places,
                    service: widget.placeSearch,
                    onChanged: (places) => setState(() => _places = places),
                  ),
                  const SizedBox(height: 28),
                  const _SectionTitle('Ta voiture ?'),
                  const _Hint(
                    'Si tu veux : tu verras le prix de ton plein, et ce que '
                    'coûte l\'aller-retour.',
                  ),
                  const SizedBox(height: 14),
                  CarFields(
                    car: _car,
                    onChanged: (car) => setState(() => _car = car),
                  ),
                  const SizedBox(height: 28),
                  const _SectionTitle('Des stations favorites ?'),
                  const _Hint(
                    'Si tu veux : touche l\'étoile d\'une station dans la '
                    'liste. Tu la retrouves avec le bouton étoile de la carte.',
                  ),
                ],
              ),
            ),
            SearchSubmitBar(onPressed: _fuels.isEmpty ? null : _submit),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: context.colors.onSurface,
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        height: 1.4,
        color: context.colors.onSurfaceMuted,
      ),
    ),
  );
}
