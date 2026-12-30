import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Ce que coûte un plein à cette station, et le trajet pour y aller.
class CarCostNote extends StatelessWidget {
  const CarCostNote({
    super.key,
    required this.car,
    required this.pricePerLitre,
    this.roadDistanceInKm,
  });

  static final NumberFormat _euros = NumberFormat('0.00', 'fr_FR');

  final Car car;
  final double pricePerLitre;

  /// `null` tant que le trajet depuis l'utilisateur n'est pas calculé.
  final double? roadDistanceInKm;

  String get _fullTank =>
      'Plein de ${car.tank} L : '
      '${_euros.format(car.fullTankCost(pricePerLitre))} €';

  String? get _roundTrip {
    final double? cost = switch (roadDistanceInKm) {
      null => null,
      final double distance => car.roundTripCost(
        pricePerLitre: pricePerLitre,
        distanceInKm: distance,
      ),
    };

    return cost == null
        ? null
        : 'Aller-retour : env. ${_euros.format(cost)} € de carburant';
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Icon(Icons.directions_car, size: 20, color: context.colors.primary),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              _fullTank,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.colors.onSurface,
              ),
            ),
            if (_roundTrip case final String roundTrip)
              Text(
                roundTrip,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.onSurfaceSubtle,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
