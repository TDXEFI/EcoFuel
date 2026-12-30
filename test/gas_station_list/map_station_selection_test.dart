import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/widget/map/map_station_selection.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gas_station_fixture.dart';

void main() {
  test('la moins chère reste sur la carte, même loin', () {
    final selection = MapStationSelection(
      stations: [
        for (int i = 1; i <= 5; i++)
          buildGasStation(
            id: '$i',
            price: 1.860 + i / 1000,
            distanceInKm: i.toDouble(),
          ),
        buildGasStation(id: 'loin', price: 1.850, distanceInKm: 45),
      ],
      fuel: FuelType.e10,
      limit: 3,
    );

    expect(selection.visible, hasLength(3));
    expect(selection.markerEntries.last.station.id, 'loin');
  });
}
