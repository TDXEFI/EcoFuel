import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/gas_station_sort_criterion.dart';
import 'package:ecofuel/gas_station_list/model/effective_price.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/widget/map/station_marker_color.dart';
import 'package:flutter/material.dart';

/// Une station placée sur la carte, avec la couleur de son marqueur.
typedef MapMarkerEntry = ({GasStation station, Color color});

/// Choisit les stations à placer sur la carte parmi celles de la zone.
class MapStationSelection {
  const MapStationSelection({
    required this.stations,
    required this.fuel,
    required this.limit,
  });

  final List<GasStation> stations;
  final FuelType fuel;

  /// Nombre maximal de stations retenues : au-delà, la carte devient
  /// illisible.
  final int limit;

  /// Stations qui ont des coordonnées et un prix pour le carburant choisi.
  List<GasStation> get _located {
    return stations
        .where(
          (station) =>
              station.latitude != 0 &&
              station.longitude != 0 &&
              station.priceFor(fuel) != null,
        )
        .toList();
  }

  /// Les meilleures stations, prix et distance confondus, au plus [limit], et
  /// toujours la moins chère : en tête de liste, elle doit être sur la carte.
  List<GasStation> get visible {
    final List<GasStation> best = EffectivePrice.best(
      _located,
      fuel: fuel,
      count: limit,
    );
    final GasStation? first = cheapest;

    return first == null || best.any((station) => station.id == first.id)
        ? best
        : [...best.take(limit - 1), first];
  }

  /// Les stations où le carburant vient de manquer, les plus proches d'abord.
  /// Comptées à part : elles ne doivent pas évincer une station qui en vend.
  List<GasStation> get missing {
    final List<GasStation> out =
        stations
            .where(
              (station) =>
                  station.latitude != 0 &&
                  station.longitude != 0 &&
                  station.isMissing(fuel),
            )
            .toList()
          ..sort(GasStationSortCriterion.distance.comparatorFor(fuel));

    return out.take(limit).toList();
  }

  /// Stations visibles et leur couleur, de la plus chère à la moins chère.
  ///
  /// L'ordre de la liste est l'ordre de dessin : les
  /// meilleurs prix passent ainsi au-dessus des autres.
  List<MapMarkerEntry> get markerEntries {
    final List<GasStation> shown = visible;

    final List<MapMarkerEntry> entries = [...shown, ...missing]
        .map(
          (station) => (
            station: station,
            color: StationMarkerColor.forStation(
              station: station,
              stations: shown,
              fuel: fuel,
            ),
          ),
        )
        .toList();

    entries.sort((a, b) => _priceOf(b.station).compareTo(_priceOf(a.station)));

    return entries;
  }

  /// La moins chère de la zone, que sa fiche signale.
  GasStation? get cheapest {
    final List<GasStation> located = _located
      ..sort(GasStationSortCriterion.price.comparatorFor(fuel));

    return located.firstOrNull;
  }

  /// Prix de la station pour le carburant choisi. Une station sans prix passe
  /// pour la plus chère, donc sous les autres marqueurs.
  double _priceOf(GasStation station) =>
      station.priceFor(fuel) ?? double.infinity;
}
