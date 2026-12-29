import 'dart:async';

import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

/// Position de l'utilisateur, suivie en continu pour le repère de la carte.
///
/// Le suivi s'arrête en arrière-plan, où il viderait la batterie pour rien.
class LivePosition extends ValueNotifier<UserCoordinates?>
    with WidgetsBindingObserver {
  LivePosition(this._watch) : super(null);

  /// En deçà, le GPS tremble sans que personne n'ait bougé.
  static const double _jitterInMeters = 3;

  final Stream<UserCoordinates> Function() _watch;

  StreamSubscription<UserCoordinates>? _subscription;

  bool _isStarted = false;

  /// Le point affiché, daté de la dernière fois où le GPS l'a confirmé : le
  /// redater dans [value] redessinerait la carte chaque seconde.
  UserCoordinates? get confirmed => _confirmed;
  UserCoordinates? _confirmed;

  void start() {
    if (_isStarted) {
      return;
    }

    _isStarted = true;
    WidgetsBinding.instance.addObserver(this);
    _listen();
  }

  /// Une position manquée n'est pas une panne : la suivante corrigera.
  void _listen() {
    _subscription ??= _watch().listen(
      _onPosition,
      onError: (Object error) => debugPrint('Suivi interrompu : $error'),
    );
  }

  void _onPosition(UserCoordinates next) {
    final UserCoordinates? known = _confirmed;

    if (known != null && identical(next.orBetter(known), known)) {
      return;
    }

    if (known != null && _isJitter(next, known)) {
      _confirmed = known.seenAt(next.locatedAt);

      return;
    }

    _confirmed = next;
    value = next;
  }

  static bool _isJitter(UserCoordinates next, UserCoordinates known) =>
      const Distance().as(
        LengthUnit.Meter,
        LatLng(known.latitude, known.longitude),
        LatLng(next.latitude, next.longitude),
      ) <
      _jitterInMeters;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _listen();
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _stop();
    }
  }

  void _stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();

    super.dispose();
  }
}
