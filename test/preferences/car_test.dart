import 'package:ecofuel/gas_station_detail/widget/car_cost_note.dart';
import 'package:ecofuel/gas_station_list/enum/fuel_type.dart';
import 'package:ecofuel/gas_station_list/enum/search_radius.dart';
import 'package:ecofuel/preferences/model/car.dart';
import 'package:ecofuel/preferences/model/user_preferences.dart';
import 'package:ecofuel/preferences/preferences_page.dart';
import 'package:ecofuel/preferences/service/user_preferences_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  Future<void> pumpNote(WidgetTester tester, Car car, {double? distance}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CarCostNote(
              car: car,
              pricePerLitre: 1.8,
              roadDistanceInKm: distance,
            ),
          ),
        ),
      );

  testWidgets('chiffre le plein et l\'aller-retour', (tester) async {
    await pumpNote(
      tester,
      const Car(tankInLitres: 40, consumptionPerHundredKm: 5),
      distance: 10,
    );

    expect(find.text('Plein de 40 L : 72,00 €'), findsOneWidget);
    expect(
      find.text('Aller-retour : env. 1,80 € de carburant'),
      findsOneWidget,
    );
  });

  testWidgets('sans voiture, compte un plein moyen et pas de trajet', (
    tester,
  ) async {
    await pumpNote(tester, const Car(), distance: 10);

    expect(find.text('Plein de 50 L : 90,00 €'), findsOneWidget);
    expect(find.textContaining('Aller-retour'), findsNothing);
  });

  testWidgets('se règle, et ne perd pas les autres réglages', (tester) async {
    tester.view.physicalSize = const Size(1200, 5000);
    addTearDown(tester.view.reset);
    UserPreferences? saved;

    await tester.pumpWidget(
      MaterialApp(
        home: PreferencesPage(
          initial: const UserPreferences(
            fuel: FuelType.diesel,
            radius: SearchRadius.fiveKm,
          ),
          onSaved: (preferences) => saved = preferences,
        ),
      ),
    );
    await tester.tap(find.text('45 L'));
    await tester.pump();
    await tester.tap(find.text('6 L/100'));
    await tester.pump();
    await tester.tap(find.text('Voir les stations'));

    expect(saved!.car.tankInLitres, 45);
    expect(saved!.car.consumptionPerHundredKm, 6);
    expect(saved!.fuel, FuelType.diesel);
  });

  test('reste sur l\'appareil, et s\'oublie', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = DeviceUserPreferencesStore(SharedPreferencesAsync());
    UserPreferences withCar(Car car) => UserPreferences(
      fuel: FuelType.e10,
      radius: SearchRadius.tenKm,
      car: car,
    );

    await store.save(
      withCar(const Car(tankInLitres: 60, consumptionPerHundredKm: 8)),
    );
    expect((await store.load())!.car.tankInLitres, 60);
    expect((await store.load())!.car.consumptionPerHundredKm, 8);

    await store.save(withCar(const Car()));
    expect((await store.load())!.car.tankInLitres, isNull);
  });
}
