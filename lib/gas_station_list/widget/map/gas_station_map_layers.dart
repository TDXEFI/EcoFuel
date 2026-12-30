import 'dart:async';

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/gas_station_list/widget/map/calm_tile_updates.dart';
import 'package:ecofuel/gas_station_list/widget/map/map_station_selection.dart';
import 'package:ecofuel/gas_station_list/widget/map/smooth_wheel_zoom.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_cluster.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_markers_layer.dart';
import 'package:ecofuel/gas_station_list/widget/map/user_position_marker.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Fond de carte, utilisateur et stations.
///
/// Les stations trop proches à l'écran se regroupent en un rond ; le
/// regroupement suit le zoom, donc la vue en garde le niveau courant.
class GasStationMapLayers extends StatefulWidget {
  const GasStationMapLayers({
    super.key,
    required this.mapController,
    required this.userPosition,
    this.livePosition,
    required this.initialZoom,
    required this.initialCameraFit,
    required this.markerEntries,
    required this.fuel,
    required this.coveredInsets,
    required this.onStationTap,
  });

  final MapController mapController;
  final LatLng userPosition;

  /// Position suivie en direct ; à défaut, celle du dernier chargement.
  final ValueListenable<UserCoordinates?>? livePosition;
  final double initialZoom;
  final CameraFit? initialCameraFit;
  final List<MapMarkerEntry> markerEntries;
  final FuelType fuel;

  /// Bords de la carte que l'interface masque en ce moment.
  final ValueListenable<EdgeInsets> coveredInsets;

  final ValueChanged<GasStation> onStationTap;

  @override
  State<GasStationMapLayers> createState() => _GasStationMapLayersState();
}

class _GasStationMapLayersState extends State<GasStationMapLayers> {
  /// Place laissée au bouton de recentrage, en bas à droite, par le crédit
  /// des tuiles.
  static const double _recenterWidth = 64;

  /// Bornes du zoom : la France entière, et le trottoir de la station.
  static const double _farthestZoom = 5;
  static const double _closestZoom = 18;

  static const String _esriCanvas =
      'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas';

  /// Esri ordonne ses tuiles ligne avant colonne.
  static const String _esriTile = 'MapServer/tile/{z}/{y}/{x}';

  /// Pas de zoom en deçà duquel les groupes ne sont pas recalculés.
  static const double _zoomStep = 0.5;

  /// Les groupes attendent la fin du pincement : les refaire en plein geste
  /// figeait la carte sur un téléphone.
  static const Duration _settleDelay = Duration(milliseconds: 140);

  final TileUpdateTransformer _baseUpdates = calmTileUpdates();
  final TileUpdateTransformer _labelUpdates = calmTileUpdates();
  final TileUpdateTransformer _underlayUpdates = calmTileUpdates(
    pinchInterval: const Duration(milliseconds: 120),
  );

  late final ValueNotifier<double> _zoom = ValueNotifier(widget.initialZoom);

  Timer? _settling;

  /// Refait le tri des tuiles une fois les nouvelles arrivées : sans cela, les
  /// noms de lieux de l'ancien zoom restent affichés, en gros, par-dessus.
  final ValueNotifier<int> _tilePass = ValueNotifier(0);
  static const Duration _tileSortDelay = Duration(milliseconds: 150);
  Timer? _tileSorting;
  DateTime _tilesSortedAt = DateTime.now();

  Widget _watchTile(BuildContext context, Widget child, TileImage tile) {
    if (tile.loadFinishedAt?.isAfter(_tilesSortedAt) ?? false) {
      _tileSorting ??= Timer(_tileSortDelay, () {
        _tileSorting = null;
        _tilesSortedAt = DateTime.now();
        _tilePass.value++;
      });
    }

    return child;
  }

  TileLayer _tileLayer(String name, TileUpdateTransformer updates) => TileLayer(
    urlTemplate: '$_esriCanvas/$name/$_esriTile',
    maxNativeZoom: 16,
    panBuffer: 0,
    tileDisplay: const TileDisplay.instantaneous(),
    tileUpdateTransformer: updates,
    tileBuilder: _watchTile,
    userAgentPackageName: 'com.example.ecofuel',
  );

  /// Carte grossière sous la vraie, trois zooms plus large et en avance sur
  /// les bords : au dézoom, elle évite le vide le temps que les tuiles nettes
  /// arrivent.
  static const int _underlaySteps = 3;

  TileLayer _underlay(String name) => TileLayer(
    urlTemplate: '$_esriCanvas/$name/$_esriTile',
    tileDimension: 256 << _underlaySteps,
    zoomOffset: -_underlaySteps.toDouble(),
    maxNativeZoom: 16,
    tileDisplay: const TileDisplay.instantaneous(),
    tileUpdateTransformer: _underlayUpdates,
    userAgentPackageName: 'com.example.ecofuel',
  );

  static const ValueListenable<UserCoordinates?> _unknownPosition =
      AlwaysStoppedAnimation(null);

  void _onZoomChanged(double zoom) {
    final double stepped = (zoom / _zoomStep).floorToDouble() * _zoomStep;

    _settling?.cancel();

    if (stepped != _zoom.value) {
      _settling = Timer(_settleDelay, () => _zoom.value = stepped);
    }
  }

  @override
  void dispose() {
    _settling?.cancel();
    _tileSorting?.cancel();
    _tilePass.dispose();
    _zoom.dispose();

    super.dispose();
  }

  /// Zoome sur les stations du groupe, qui se séparent alors.
  void _zoomInto(StationCluster cluster) {
    widget.mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([
          for (final station in cluster.stations)
            LatLng(station.latitude, station.longitude),
        ]),
        padding: const EdgeInsets.all(80),
        maxZoom: _closestZoom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String canvas = Theme.of(context).brightness == Brightness.dark
        ? 'Dark_Gray'
        : 'Light_Gray';

    final Widget map = FlutterMap(
      mapController: widget.mapController,
      options: MapOptions(
        initialCenter: widget.userPosition,
        initialZoom: widget.initialZoom,
        initialCameraFit: widget.initialCameraFit,
        minZoom: _farthestZoom,
        maxZoom: _closestZoom,
        // Sans rotation : deux doigts jamais parallèles faisaient tourner la
        // carte à chaque zoom. La molette passe par [SmoothWheelZoom].
        interactionOptions: const InteractionOptions(
          flags:
              InteractiveFlag.all &
              ~InteractiveFlag.rotate &
              ~InteractiveFlag.scrollWheelZoom,
        ),
        // Première carte : rien à attendre.
        onMapReady: () => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _zoom.value =
                (widget.mapController.camera.zoom / _zoomStep).floorToDouble() *
                _zoomStep;
          }
        }),
        onPositionChanged: (camera, _) => _onZoomChanged(camera.zoom),
      ),
      children: [
        // =============================
        // FOND DE CARTE
        // =============================
        // « Light Gray Canvas » d'Esri : des gris doux et des routes
        // blanches, pour que seuls les prix ressortent, comme sur la
        // maquette ; en mode sombre, son pendant « Dark Gray Canvas ». Les
        // noms de lieux viennent d'une seconde couche, posée par-dessus. Esri
        // ne dessine pas au-delà du zoom 16 : la carte agrandit alors les
        // dernières tuiles.
        _underlay('World_${canvas}_Base'),
        ValueListenableBuilder<int>(
          valueListenable: _tilePass,
          builder: (context, _, _) =>
              _tileLayer('World_${canvas}_Base', _baseUpdates),
        ),
        ValueListenableBuilder<int>(
          valueListenable: _tilePass,
          builder: (context, _, _) =>
              _tileLayer('World_${canvas}_Reference', _labelUpdates),
        ),

        // =============================
        // UTILISATEUR, SOUS LES STATIONS
        // =============================
        // Sa propre couche : un pas de côté ne redessine pas les stations.
        ValueListenableBuilder<UserCoordinates?>(
          valueListenable: widget.livePosition ?? _unknownPosition,
          builder: (context, live, _) => MarkerLayer(
            markers: [
              buildUserPositionMarker(
                live == null
                    ? widget.userPosition
                    : LatLng(live.latitude, live.longitude),
              ),
            ],
          ),
        ),

        // =============================
        // STATIONS
        // =============================
        ValueListenableBuilder<double>(
          valueListenable: _zoom,
          builder: (context, zoom, _) => StationMarkersLayer(
            clusters: StationClusterer.cluster(
              widget.markerEntries,
              zoom: zoom,
            ),
            fuel: widget.fuel,
            onTap: _onMarkerTap,
          ),
        ),

        // La licence des tuiles exige que le crédit reste visible : il suit
        // le bord de la feuille au lieu de passer dessous, et se tient à
        // gauche du bouton de recentrage, posé au même niveau.
        ValueListenableBuilder<EdgeInsets>(
          valueListenable: widget.coveredInsets,
          builder: (context, insets, child) => Padding(
            padding: insets + const EdgeInsets.only(right: _recenterWidth),
            child: child,
          ),
          child: const _MapCredit(),
        ),
      ],
    );

    return SmoothWheelZoom(
      controller: widget.mapController,
      minZoom: _farthestZoom,
      maxZoom: _closestZoom,
      child: map,
    );
  }

  void _onMarkerTap(StationCluster cluster) {
    // Au plus près, un groupe ne se sépare plus : ses stations se touchent.
    if (cluster.isSingle || widget.mapController.camera.zoom >= _closestZoom) {
      widget.onStationTap(cluster.best.station);
    } else {
      _zoomInto(cluster);
    }
  }
}

class _MapCredit extends StatelessWidget {
  const _MapCredit();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomRight,
    child: IgnorePointer(
      child: Text(
        'Esri, HERE, Garmin, © OpenStreetMap',
        style: TextStyle(fontSize: 9, color: context.colors.onSurfaceMuted),
      ),
    ),
  );
}
