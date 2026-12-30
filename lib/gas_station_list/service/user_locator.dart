import 'package:ecofuel/gas_station_list/enum/missing_position_cause.dart';
import 'package:ecofuel/gas_station_list/model/geo_distance.dart';
import 'package:ecofuel/gas_station_list/model/missing_position_exception.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Position de l'utilisateur, volontairement découplée de `Position` du paquet
/// geolocator pour que la couche service reste testable sans plugin natif.
class UserCoordinates {
  const UserCoordinates({
    required this.latitude,
    required this.longitude,
    this.accuracyInMeters,
    this.locatedAt,
  });

  /// Au-delà, un trajet court peut être faux de plusieurs minutes. Android
  /// ne donne qu'à 2 ou 3 km près quand la position exacte est refusée.
  static const double _roughBeyondInMeters = 500;

  static const double _preciseWithinInMeters = 100;

  /// Au-delà, on a pu rouler : mieux vaut une position vague que périmée.
  static const Duration _staleAfter = Duration(minutes: 3);

  /// Sauf si la position vague la confirme : à l'arrêt, le GPS se tait.
  static const Duration _confirmedStaleAfter = Duration(minutes: 15);

  final double latitude;
  final double longitude;

  /// Marge d'erreur annoncée par l'appareil, `null` si inconnue.
  final double? accuracyInMeters;

  final DateTime? locatedAt;

  bool get isRough => (accuracyInMeters ?? 0) > _roughBeyondInMeters;

  bool get isPrecise => (accuracyInMeters ?? 0) <= _preciseWithinInMeters;

  /// Cette position, ou [known] si elle est meilleure et encore récente.
  ///
  /// Un téléphone alterne GPS et antennes : une réponse vague, prise pour un
  /// déplacement, enverrait de l'autre côté du fleuve.
  UserCoordinates orBetter(UserCoordinates? known) {
    final double accuracy = accuracyInMeters ?? 0;

    if (known == null ||
        isPrecise ||
        accuracy <= (known.accuracyInMeters ?? 0) ||
        known._isOlderThan(
          _covers(known) ? _confirmedStaleAfter : _staleAfter,
        )) {
      return this;
    }

    return known;
  }

  UserCoordinates seenAt(DateTime? time) => UserCoordinates(
    latitude: latitude,
    longitude: longitude,
    accuracyInMeters: accuracyInMeters,
    locatedAt: time,
  );

  bool _covers(UserCoordinates other) =>
      GeoDistance.betweenInMeters(
        latitudeA: latitude,
        longitudeA: longitude,
        latitudeB: other.latitude,
        longitudeB: other.longitude,
      ) <=
      (accuracyInMeters ?? 0);

  bool _isOlderThan(Duration age) {
    final DateTime? time = locatedAt;

    return time != null && DateTime.now().difference(time) > age;
  }
}

/// Source de la position de l'utilisateur. [GeolocatorUserLocator] interroge le
/// GPS ; [FixedUserLocator] permet de s'en passer en test et en développement.
abstract interface class UserLocator {
  Future<UserCoordinates> currentCoordinates();

  /// Vrai si la position est autorisée : la chercher ne posera pas de question.
  Future<bool> isGranted();

  /// Ouvre les réglages du téléphone ; faux là où c'est impossible, comme dans
  /// un navigateur.
  Future<bool> openSettings(MissingPositionCause cause);

  /// Chaque nouvelle position, tant que quelqu'un écoute.
  Stream<UserCoordinates> watch();
}

/// Implémentation réelle : demande la permission puis interroge le GPS.
///
/// Sans limite, un navigateur qui ne trouve pas la position laisserait
/// l'écran chercher sans fin. Les limites sont posées ici : sur le web, le
/// paquet geolocator convertit mal `timeLimit` et attendrait mille fois plus.
class GeolocatorUserLocator implements UserLocator {
  const GeolocatorUserLocator();

  static const Duration _preciseLimit = Duration(seconds: 8);

  /// Le temps de répondre à la demande d'autorisation du navigateur.
  static const Duration _firstAnswerLimit = Duration(seconds: 20);

  static const Duration _approximateLimit = Duration(seconds: 12);

  @override
  Future<UserCoordinates> currentCoordinates() async {
    final bool isFirstTime = await _prepare();

    return _toCoordinates(
      await _locate(isFirstTime ? _firstAnswerLimit : _preciseLimit),
    );
  }

  @override
  Future<bool> isGranted() async {
    try {
      final LocationPermission permission = await Geolocator.checkPermission();

      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openSettings(MissingPositionCause cause) async {
    if (kIsWeb) {
      return false;
    }

    return switch (cause) {
      MissingPositionCause.off => Geolocator.openLocationSettings(),
      MissingPositionCause.blocked => Geolocator.openAppSettings(),
    };
  }

  /// Un navigateur répond « refusé » aussi quand la localisation du téléphone
  /// est coupée ou la question fermée : seul un refus enregistré bloque.
  Future<MissingPositionException> _refusal() async {
    try {
      if (await Geolocator.checkPermission() !=
          LocationPermission.deniedForever) {
        return const MissingPositionException(MissingPositionCause.off);
      }
    } catch (_) {
      // Sans réponse du navigateur, les réglages restent la voie sûre.
    }

    return const MissingPositionException(MissingPositionCause.blocked);
  }

  /// Vérifie la permission ; vrai quand le navigateur va encore la demander.
  Future<bool> _prepare() async {
    if (kIsWeb) {
      // Le navigateur pose la question lui-même en cherchant la position.
      try {
        return await Geolocator.checkPermission() == LocationPermission.denied;
      } catch (_) {
        return true;
      }
    }

    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const MissingPositionException(MissingPositionCause.off);
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const MissingPositionException(MissingPositionCause.off);
    }

    if (permission == LocationPermission.deniedForever) {
      throw const MissingPositionException(MissingPositionCause.blocked);
    }

    return false;
  }

  /// Le GPS d'abord ; en intérieur il peut se taire, la position approchée
  /// du réseau suffit alors largement pour chercher une station.
  Future<Position> _locate(Duration preciseLimit) async {
    try {
      return await _ask(LocationAccuracy.high).timeout(preciseLimit);
    } on PermissionDeniedException {
      throw await _refusal();
    } catch (_) {
      return _approximate();
    }
  }

  Future<Position> _approximate() async {
    try {
      return await _ask(LocationAccuracy.low).timeout(_approximateLimit);
    } on PermissionDeniedException {
      throw await _refusal();
    } catch (_) {
      final Position? last = kIsWeb
          ? null
          : await Geolocator.getLastKnownPosition();

      return last ??
          (throw const MissingPositionException(MissingPositionCause.off));
    }
  }

  @override
  Stream<UserCoordinates> watch() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
  ).map(_toCoordinates);

  static UserCoordinates _toCoordinates(Position position) => UserCoordinates(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracyInMeters: position.accuracy,
    locatedAt: DateTime.now(),
  );

  static Future<Position> _ask(LocationAccuracy accuracy) =>
      Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: accuracy),
      );
}

/// Position figée : développer sur une machine sans GPS fiable (PC de bureau,
/// CI) et rendre les tests reproductibles.
class FixedUserLocator implements UserLocator {
  const FixedUserLocator(this.coordinates);

  final UserCoordinates coordinates;

  @override
  Future<UserCoordinates> currentCoordinates() async => coordinates;

  @override
  Future<bool> isGranted() async => true;

  @override
  Future<bool> openSettings(MissingPositionCause cause) async => false;

  @override
  Stream<UserCoordinates> watch() => Stream.value(coordinates);
}
