import 'package:ecofuel/place_search/widget/search_option_chips.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:flutter/material.dart';

/// Réservoir et consommation, en pastilles : rien à taper, rien d'obligatoire.
class CarFields extends StatelessWidget {
  const CarFields({super.key, required this.car, required this.onChanged});

  static const String _unknown = 'Je ne sais pas';

  final Car car;
  final ValueChanged<Car> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 20,
    children: [
      SearchOptionChips<int?>(
        title: 'Réservoir, en litres',
        values: const [null, ...Car.tankChoices],
        labelOf: (litres) => litres == null ? _unknown : '$litres L',
        selected: car.tankInLitres,
        onSelected: (litres) => onChanged(
          Car(
            tankInLitres: litres,
            consumptionPerHundredKm: car.consumptionPerHundredKm,
          ),
        ),
      ),
      SearchOptionChips<int?>(
        title: 'Consommation aux 100 km',
        values: const [null, ...Car.consumptionChoices],
        labelOf: (litres) => litres == null ? _unknown : '$litres L/100',
        selected: car.consumptionPerHundredKm,
        onSelected: (litres) => onChanged(
          Car(tankInLitres: car.tankInLitres, consumptionPerHundredKm: litres),
        ),
      ),
    ],
  );
}
