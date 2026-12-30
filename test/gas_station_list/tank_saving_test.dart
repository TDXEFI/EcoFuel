import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/model/tank_saving.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gas_station_fixture.dart';

void main() {
  int? savingBetween(double best, double other, {int tank = 50}) {
    final cheapest = buildGasStation(id: 'a', price: best, distanceInKm: 1);

    return TankSaving.inEuros(
      cheapest: cheapest,
      stations: [
        cheapest,
        buildGasStation(id: 'b', price: other, distanceInKm: 2),
      ],
      fuel: FuelType.e10,
      tankInLitres: tank,
    );
  }

  test('compte le gain sur 50 litres face à la plus chère', () {
    expect(savingBetween(1.800, 1.980), 9);
  });

  test('compte sur le réservoir de l\'utilisateur', () {
    expect(savingBetween(1.800, 1.980, tank: 30), 5);
  });

  test('arrondit en dessous, sans promettre plus', () {
    expect(savingBetween(1.800, 1.839), 1);
  });

  test('ne dit rien d\'un gain sous un euro', () {
    expect(savingBetween(1.800, 1.810), isNull);
  });
}
