import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/gas_station_sort_criterion.dart';
import 'package:ecofuel/gas_station_list/model/gas_station.dart';
import 'package:ecofuel/gas_station_list/model/tank_saving.dart';
import 'package:ecofuel/gas_station_list/widget/gas_station_card.dart';
import 'package:ecofuel/gas_station_list/widget/message_state.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:ecofuel/trip/model/trip_corridor.dart';
import 'package:ecofuel/trip/model/trip_route.dart';
import 'package:ecofuel/trip/model/trip_search.dart';
import 'package:flutter/material.dart';

/// Les stations du trajet, la moins chère d'abord.
class TripResults extends StatelessWidget {
  const TripResults({
    super.key,
    required this.search,
    required this.fuel,
    required this.car,
    required this.onStationTap,
  });

  final TripSearch search;
  final FuelType fuel;
  final Car car;
  final ValueChanged<GasStation> onStationTap;

  static String _duration(double minutes) {
    final int total = minutes.round();

    return total < 60
        ? '$total min'
        : '${total ~/ 60} h ${(total % 60).toString().padLeft(2, '0')}';
  }

  String _summary(TripRoute route, int count) => [
    '${route.distanceInKm.round()} km',
    'env. ${_duration(route.durationInMinutes)} sans bouchons',
    '$count station${count > 1 ? 's' : ''} à moins de '
        '${TripCorridor.widthInKm.round()} km de la route à vol d\'oiseau',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    if (search.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (search.failure case final TripFailure failure) {
      return MessageState(
        icon: Icons.error_outline,
        iconColor: Theme.of(context).colorScheme.error,
        message: failure.message,
        onRetry: search.search,
      );
    }

    final TripRoute? route = search.route;

    if (route == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: _Note(
          'Choisis ton arrivée : tu verras les stations au bord de la route, '
          'la moins chère d\'abord.',
        ),
      );
    }

    final List<GasStation> stations =
        search.stations
            .where((station) => station.priceFor(fuel) != null)
            .toList()
          ..sort(GasStationSortCriterion.price.comparatorFor(fuel));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: stations.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _Note(
            '${_summary(route, stations.length)}. Les kilomètres de chaque '
            'station se comptent depuis le départ.',
          );
        }

        final GasStation station = stations[index - 1];
        void onTap() => onStationTap(station);

        return index == 1
            ? GasStationCard.highlighted(
                station,
                key: ValueKey(station.id),
                fuel: fuel,
                onTap: onTap,
                tankInLitres: car.tank,
                savingInEuros: TankSaving.inEuros(
                  cheapest: station,
                  stations: stations,
                  fuel: fuel,
                  tankInLitres: car.tank,
                ),
              )
            : GasStationCard.standard(
                station,
                key: ValueKey(station.id),
                fuel: fuel,
                onTap: onTap,
              );
      },
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        height: 1.4,
        color: context.colors.onSurfaceSubtle,
      ),
    ),
  );
}
