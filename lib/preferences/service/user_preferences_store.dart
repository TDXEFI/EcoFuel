import 'dart:convert';

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/place_search/model/search_place.dart';
import 'package:ecofuel/preferences/enum/saved_place.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/preferences/model/user_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Où les réglages sont gardés d'un lancement à l'autre.
abstract interface class UserPreferencesStore {
  /// `null` si rien n'a encore été réglé.
  Future<UserPreferences?> load();

  Future<void> save(UserPreferences preferences);
}

/// Clés des préférences de l'application. Renommer une valeur renomme la clé
/// stockée : les réglages déjà enregistrés seraient perdus.
enum _PreferenceKey {
  preferredFuel,
  secondFuel,
  searchRadius,

  /// Temps de route, remplacé par [searchRadius] : lu seulement.
  travelTime,
  homePlace,
  workPlace,
  carTank,
  carConsumption;

  static _PreferenceKey ofPlace(SavedPlace place) => switch (place) {
    SavedPlace.home => homePlace,
    SavedPlace.work => workPlace,
  };
}

/// Garde les réglages dans les préférences de l'appareil : rien n'est envoyé.
class DeviceUserPreferencesStore implements UserPreferencesStore {
  DeviceUserPreferencesStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<UserPreferences?> load() async {
    final FuelType? fuel = FuelType.values
        .asNameMap()[await _read(_PreferenceKey.preferredFuel)];
    final SearchRadius? radius = await _readRadius();

    if (fuel == null || radius == null) {
      return null;
    }

    return UserPreferences(
      fuel: fuel,
      secondFuel: FuelType.values
          .asNameMap()[await _read(_PreferenceKey.secondFuel)],
      radius: radius,
      places: {
        for (final kind in SavedPlace.values) kind: ?await _readPlace(kind),
      },
      car: Car(
        tankInLitres: await _readChoice(
          _PreferenceKey.carTank,
          Car.tankChoices,
        ),
        consumptionPerHundredKm: await _readChoice(
          _PreferenceKey.carConsumption,
          Car.consumptionChoices,
        ),
      ),
    );
  }

  @override
  Future<void> save(UserPreferences preferences) async {
    final FuelType? secondFuel = preferences.secondFuel;

    await _write(_PreferenceKey.preferredFuel, preferences.fuel);
    await _write(_PreferenceKey.searchRadius, preferences.radius);

    if (secondFuel == null) {
      await _preferences.remove(_PreferenceKey.secondFuel.name);
    } else {
      await _write(_PreferenceKey.secondFuel, secondFuel);
    }

    for (final kind in SavedPlace.values) {
      await _savePlace(kind, preferences.places[kind]);
    }

    await _saveChoice(_PreferenceKey.carTank, preferences.car.tankInLitres);
    await _saveChoice(
      _PreferenceKey.carConsumption,
      preferences.car.consumptionPerHundredKm,
    );
  }

  /// Un appareil réglé en minutes, ou sur un rayon disparu, garde un rayon proche de ce qu'il voyait,
  /// sans qu'on lui repose les questions.
  Future<SearchRadius?> _readRadius() async {
    final String? stored = await _read(_PreferenceKey.searchRadius);

    return SearchRadius.values.asNameMap()[stored] ??
        switch (stored ?? await _read(_PreferenceKey.travelTime)) {
          // Les anciens rayons de 20 et 30 km.
          'twentyKm' || 'thirtyKm' => SearchRadius.twentyFiveKm,
          'tenMinutes' => SearchRadius.fiveKm,
          'fifteenMinutes' => SearchRadius.tenKm,
          'twentyMinutes' => SearchRadius.tenKm,
          'thirtyMinutes' => SearchRadius.twentyFiveKm,
          _ => null,
        };
  }

  /// Une adresse illisible se redemande sans perdre les autres réglages.
  Future<SearchPlace?> _readPlace(SavedPlace kind) async {
    final String? stored = await _read(_PreferenceKey.ofPlace(kind));

    if (stored == null) {
      return null;
    }

    try {
      return SearchPlace.fromJson(jsonDecode(stored) as Map<String, dynamic>);
    } catch (error) {
      debugPrint('Adresse illisible : $error');

      return null;
    }
  }

  Future<void> _savePlace(SavedPlace kind, SearchPlace? place) {
    final String key = _PreferenceKey.ofPlace(kind).name;

    return place == null
        ? _preferences.remove(key)
        : _preferences.setString(key, jsonEncode(place.toJson()));
  }

  /// Une valeur retirée des [choices] redevient inconnue : aucune pastille ne
  /// pourrait la montrer.
  Future<int?> _readChoice(_PreferenceKey key, List<int> choices) async {
    final int? stored = await _preferences.getInt(key.name);

    return choices.contains(stored) ? stored : null;
  }

  Future<void> _saveChoice(_PreferenceKey key, int? value) => value == null
      ? _preferences.remove(key.name)
      : _preferences.setInt(key.name, value);

  Future<String?> _read(_PreferenceKey key) => _preferences.getString(key.name);

  Future<void> _write(_PreferenceKey key, Enum value) =>
      _preferences.setString(key.name, value.name);
}
