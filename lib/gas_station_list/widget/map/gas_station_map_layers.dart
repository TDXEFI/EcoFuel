import 'dart:async';

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/service/user_locator.dart';
import 'package:ecofuel/gas_station_list/widget/map/calm_tile_updates.dart';
import 'package:ecofuel/gas_station_list/widget/map/cluster_marker.dart';
import 'package:ecofuel/gas_station_list/widget/map/gas_station_marker.dart';
import 'package:ecofuel/gas_station_list/widget/map/map_station_selection.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_cluster.dart';
import 'package:ecofuel/gas_station_list/widget/map/user_position_marker.dart';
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

  late final ValueNotifier<double> _zoom = ValueNotifier(widget.initialZoom);

  Timer? _settling;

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
        maxZoom: 17,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String canvas = Theme.of(context).brightness == Brightness.dark
        ? 'Dark_Gray'
        : 'Light_Gray';

    return FlutterMap(
      mapController: widget.mapController,
      options: MapOptions(
        initialCenter: widget.userPosition,
        initialZoom: widget.initialZoom,
        initialCameraFit: widget.initialCameraFit,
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
        TileLayer(
          urlTemplate: '$_esriCanvas/World_${canvas}_Base/$_esriTile',
          maxNativeZoom: 16,
          panBuffer: 0,
          tileDisplay: const TileDisplay.instantaneous(),
          tileUpdateTransformer: _baseUpdates,
          userAgentPackageName: 'com.example.ecofuel',
        ),
        TileLayer(
          urlTemplate: '$_esriCanvas/World_${canvas}_Reference/$_esriTile',
          maxNativeZoom: 16,
          panBuffer: 0,
          tileDisplay: const TileDisplay.instantaneous(),
          tileUpdateTransformer: _labelUpdates,
          userAgentPackageName: 'com.example.ecofuel',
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
          builder: (context, zoom, _) =>
              MarkerLayer(markers: _buildMarkers(context, zoom)),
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
          child: RichAttributionWidget(
            attributions: const [
              TextSourceAttribution('Esri, HERE, Garmin'),
              TextSourceAttribution('OpenStreetMap contributors'),
            ],
          ),
        ),
      ],
    );
  }

  List<Marker> _buildMarkers(BuildContext context, double zoom) {
    final List<StationCluster> clusters = StationClusterer.cluster(
      widget.markerEntries,
      zoom: zoom,
    );
    final Brightness brightness = Theme.of(context).brightness;

    return [
      // Dessinés dans l'ordre reçu, les meilleurs prix en dernier donc
      // au-dessus des autres.
      for (final cluster in clusters.reversed)
        cluster.isSingle
            ? buildGasStationMarker(
                context: context,
                station: cluster.best.station,
                fuel: widget.fuel,
                markerColor: cluster.best.color,
                onTap: () => widget.onStationTap(cluster.best.station),
              )
            : buildClusterMarker(
                cluster: cluster,
                fuel: widget.fuel,
                brightness: brightness,
                onTap: () => _zoomInto(cluster),
              ),
    ];
  }
}
