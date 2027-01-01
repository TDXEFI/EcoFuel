import 'dart:math' as math;

import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_cluster.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_marker_color.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_marker_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:latlong2/latlong.dart';

/// Les prix des stations sur la carte, peints d'un seul tenant : un widget par
/// station figeait le zoom sur un téléphone.
class StationMarkersLayer extends StatefulWidget {
  const StationMarkersLayer({
    super.key,
    required this.clusters,
    required this.fuel,
    required this.onTap,
  });

  /// La moins chère d'abord.
  final List<StationCluster> clusters;
  final FuelType fuel;
  final ValueChanged<StationCluster> onTap;

  @override
  State<StationMarkersLayer> createState() => _StationMarkersLayerState();
}

class _StationMarkersLayerState extends State<StationMarkersLayer> {
  static final NumberFormat _priceFormat = NumberFormat('0.000', 'fr_FR');

  static const String _outOfStock = 'Rupture';

  final Map<StationMarkerLook, StationMarkerImage> _images = {};

  /// Positions au zoom 0 : à tout autre zoom, il suffit de les agrandir.
  List<Offset>? _projected;

  /// Ce qui a servi à dessiner les images ; s'il change, elles sont refaites.
  (double, TextScaler, String?)? _drawnWith;

  @override
  void initState() {
    super.initState();

    PaintingBinding.instance.systemFonts.addListener(_onFontsLoaded);
  }

  @override
  void didUpdateWidget(covariant StationMarkersLayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    _projected = null;
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_onFontsLoaded);
    _forgetImages();

    super.dispose();
  }

  /// La police arrive après le premier affichage.
  void _onFontsLoaded() => setState(_forgetImages);

  void _forgetImages() {
    for (final image in _images.values) {
      image.dispose();
    }

    _images.clear();
  }

  StationMarkerLook _lookOf(StationCluster cluster) {
    final double? price = cluster.best.station.priceFor(widget.fuel);

    return StationMarkerLook(
      text: price == null ? _outOfStock : '${_priceFormat.format(price)} €',
      color: cluster.best.color,
      isBest: cluster.best.color == StationMarkerColor.cheapest,
      count: cluster.entries.length,
    );
  }

  String _labelOf(StationCluster cluster, StationMarkerLook look) =>
      cluster.isSingle
      ? '${GasStationCard.titleFor(cluster.best.station)}, ${look.text}'
      : look.text == _outOfStock
      ? '${look.count} stations en rupture, zoomer'
      : '${look.count} stations dès ${look.text}, zoomer';

  @override
  Widget build(BuildContext context) {
    final MapCamera camera = MapCamera.of(context);
    final drawnWith = (
      MediaQuery.devicePixelRatioOf(context),
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
      Theme.of(context).textTheme.bodyMedium?.fontFamily,
    );

    if (drawnWith != _drawnWith) {
      _forgetImages();
      _drawnWith = drawnWith;
    }

    final List<Offset> projected = _projected ??= [
      for (final cluster in widget.clusters)
        camera.projectAtZoom(LatLng(cluster.latitude, cluster.longitude), 0),
    ];
    final double scale = math.pow(2, camera.zoom).toDouble();
    final Offset origin = camera.pixelOrigin;
    final Rect screen = (Offset.zero & camera.size).inflate(80);

    final markers = <_PlacedMarker>[
      for (final (index, cluster) in widget.clusters.indexed)
        if (projected[index] * scale - origin case final Offset point
            when screen.contains(point))
          _place(cluster, point),
    ];

    return MobileLayerTransformer(
      child: GestureDetector(
        onTapUp: (details) => _onTap(markers, details.localPosition),
        child: CustomPaint(
          size: Size.infinite,
          painter: _StationMarkersPainter(markers, widget.onTap),
        ),
      ),
    );
  }

  _PlacedMarker _place(StationCluster cluster, Offset point) {
    final (double pixelRatio, TextScaler textScaler, String? fontFamily) =
        _drawnWith!;
    final StationMarkerLook look = _lookOf(cluster);
    final StationMarkerImage image = _images[look] ??= StationMarkerImage.draw(
      look,
      pixelRatio: pixelRatio,
      textScaler: textScaler,
      fontFamily: fontFamily,
    );
    final Offset corner = point - image.tip;

    return _PlacedMarker(
      cluster: cluster,
      label: _labelOf(cluster, look),
      image: image,
      // Au pixel près, le texte reste net.
      corner: Offset(
        (corner.dx * pixelRatio).roundToDouble() / pixelRatio,
        (corner.dy * pixelRatio).roundToDouble() / pixelRatio,
      ),
    );
  }

  void _onTap(List<_PlacedMarker> markers, Offset position) {
    final _PlacedMarker? touched = markers
        .where((marker) => marker.touchArea.contains(position))
        .firstOrNull;

    if (touched != null) {
      widget.onTap(touched.cluster);
    }
  }
}

class _PlacedMarker {
  const _PlacedMarker({
    required this.cluster,
    required this.label,
    required this.image,
    required this.corner,
  });

  final StationCluster cluster;
  final String label;
  final StationMarkerImage image;
  final Offset corner;

  /// Un peu plus que l'étiquette, à la taille d'un doigt.
  Rect get touchArea => image.bubble.shift(corner).inflate(8);
}

class _StationMarkersPainter extends CustomPainter {
  const _StationMarkersPainter(this.markers, this.onTap);

  final List<_PlacedMarker> markers;
  final ValueChanged<StationCluster> onTap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..filterQuality = FilterQuality.low;

    // Les meilleurs prix en dernier, donc au-dessus des autres.
    for (final marker in markers.reversed) {
      final image = marker.image;

      canvas.drawImageRect(
        image.image,
        Offset.zero &
            Size(image.image.width.toDouble(), image.image.height.toDouble()),
        marker.corner & image.size,
        paint,
      );
    }
  }

  /// Entre les étiquettes, les gestes restent à la carte.
  @override
  bool hitTest(Offset position) =>
      markers.any((marker) => marker.touchArea.contains(position));

  @override
  bool shouldRepaint(covariant _StationMarkersPainter oldDelegate) => true;

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        for (final marker in markers)
          CustomPainterSemantics(
            rect: marker.touchArea,
            properties: SemanticsProperties(
              button: true,
              label: marker.label,
              textDirection: TextDirection.ltr,
              onTap: () => onTap(marker.cluster),
            ),
          ),
      ];
}
