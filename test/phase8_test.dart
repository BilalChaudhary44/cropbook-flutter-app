import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/expense_store.dart';
import 'package:cropbook/core/utils/farm_calculators.dart';
import 'package:cropbook/core/utils/lease_store.dart';
import 'package:cropbook/core/utils/machinery_store.dart';
import 'package:cropbook/core/utils/pest_store.dart';

const _phone = '3001234567';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  group('MachineryStore', () {
    test('add stores a machine and a fuel entry computes litres × rate',
        () async {
      final machine = await MachineryStore.add(
        name: 'Massey 240',
        type: 'Tractor',
        model: 'MF-240',
        year: 2018,
        purchaseCost: 1400000,
      );
      expect(machine.id.isNotEmpty, isTrue);

      final fuel = await MachineryStore.addFuel(
        machineId: machine.id,
        date: '05 Mar 2026',
        litres: 40,
        ratePerLitre: 280,
        hours: 8,
        fieldName: 'North Field',
      );
      expect(fuel.cost, 11200);

      expect(await MachineryStore.totalFuelCost(), 11200);
      expect(await MachineryStore.totalLitres(), 40);
      expect(await MachineryStore.totalHours(machine.id), 8);
    });

    test('delete removes the machine and its fuel log', () async {
      final machine = await MachineryStore.add(name: 'Pump', type: 'Tube well');
      await MachineryStore.addFuel(
        machineId: machine.id,
        date: '01 Mar 2026',
        litres: 15,
        ratePerLitre: 280,
      );
      expect(await MachineryStore.fuelLog(), hasLength(1));

      await MachineryStore.delete(machine.id);
      expect(await MachineryStore.load(), isEmpty);
      expect(await MachineryStore.fuelLog(), isEmpty);
    });

    test('fuelFor returns only that machine, newest first', () async {
      final a = await MachineryStore.add(name: 'A', type: 'Tractor');
      final b = await MachineryStore.add(name: 'B', type: 'Tractor');
      await MachineryStore.addFuel(
        machineId: a.id,
        date: '01 Mar 2026',
        litres: 10,
        ratePerLitre: 280,
      );
      await MachineryStore.addFuel(
        machineId: a.id,
        date: '10 Mar 2026',
        litres: 20,
        ratePerLitre: 280,
      );
      await MachineryStore.addFuel(
        machineId: b.id,
        date: '05 Mar 2026',
        litres: 5,
        ratePerLitre: 280,
      );

      final forA = await MachineryStore.fuelFor(a.id);
      expect(forA, hasLength(2));
      expect(forA.first.date, '10 Mar 2026');
    });
  });

  group('PestStore', () {
    test('add stores a record and totalCost sums treatment costs', () async {
      final r = await PestStore.add(
        fieldName: 'North Field',
        cropName: 'Wheat',
        pestName: 'Aphid',
        severity: 'Medium',
        action: 'Spray',
        product: 'Confidor',
        date: '05 Mar 2026',
        cost: 3500,
      );
      expect(r.id.isNotEmpty, isTrue);

      await PestStore.add(
        fieldName: 'North Field',
        pestName: 'Rust',
        severity: 'High',
        action: 'Spray',
        date: '06 Mar 2026',
        cost: 1500,
      );

      expect(await PestStore.totalCost(), 5000);
      expect(await PestStore.highCount(), 1);
      expect(await PestStore.topPest(), 'Aphid');
    });

    test('sorted returns the newest sighting first', () async {
      await PestStore.add(
        pestName: 'Old',
        severity: 'Low',
        action: 'Monitoring',
        date: '01 Jan 2026',
      );
      await PestStore.add(
        pestName: 'New',
        severity: 'Low',
        action: 'Monitoring',
        date: '01 Mar 2026',
      );

      final list = await PestStore.sorted();
      expect(list.first.pestName, 'New');
    });
  });

  group('LeaseStore', () {
    test('add stores an agreement and totalPayable sums the rent', () async {
      await LeaseStore.add(
        landlord: 'Malik Ahmad',
        fieldName: 'Tube-well Field',
        area: 3,
        areaUnit: 'acre',
        type: 'Cash rent',
        rent: 60000,
        startDate: '01 Jan 2026',
      );
      expect(await LeaseStore.totalPayable(), 60000);
      expect(await LeaseStore.outstanding(), 60000);
      expect(await LeaseStore.leasedAcres(), 3);
    });

    test('leasedAcres converts kanal to acres', () async {
      await LeaseStore.add(
        landlord: 'A',
        fieldName: 'F',
        area: 8,
        areaUnit: 'kanal',
        rent: 10000,
        startDate: '01 Jan 2026',
      );
      expect(await LeaseStore.leasedAcres(), 1);
    });

    test('addPayment is capped at the rent and markSettled clears the rest',
        () async {
      final lease = await LeaseStore.add(
        landlord: 'A',
        fieldName: 'F',
        rent: 10000,
        startDate: '01 Jan 2026',
      );

      await LeaseStore.addPayment(lease.id, 15000);
      var saved = (await LeaseStore.load()).first;
      expect(saved.paid, 10000);
      expect(saved.outstanding, 0);
      expect(saved.settled, isTrue);

      // Reset for the markSettled path.
      await LeaseStore.update(saved.copyWith(paid: 2000));
      await LeaseStore.markSettled(lease.id);
      saved = (await LeaseStore.load()).first;
      expect(saved.paid, 10000);
      expect(saved.settled, isTrue);
    });

    test('stores and reloads the agreement photo path', () async {
      await LeaseStore.add(
        landlord: 'Malik Ahmad',
        fieldName: 'F',
        rent: 50000,
        startDate: '01 Jan 2026',
        photoPath: '/data/lease_123.jpg',
      );

      final saved = (await LeaseStore.load()).first;
      expect(saved.photoPath, '/data/lease_123.jpg');
    });

    test('agreement without a photo defaults to an empty path', () async {
      await LeaseStore.add(
        landlord: 'A',
        fieldName: 'F',
        rent: 5000,
        startDate: '01 Jan 2026',
      );

      final saved = (await LeaseStore.load()).first;
      expect(saved.photoPath, '');
    });
  });

  group('FarmCalculators', () {
    test('seed needed, bags and cost scale with area', () {
      expect(
        FarmCalculators.seedNeededKg(areaAcres: 5, kgPerAcre: 40),
        200,
      );
      expect(
        FarmCalculators.seedBags(areaAcres: 5, kgPerAcre: 40, kgPerBag: 50),
        4,
      );
      expect(
        FarmCalculators.seedCost(
          areaAcres: 5,
          kgPerAcre: 40,
          kgPerBag: 50,
          pricePerBag: 5000,
        ),
        20000,
      );
    });

    test('fertilizer bags, nitrogen and cost', () {
      expect(
        FarmCalculators.fertilizerBags(areaAcres: 5, bagsPerAcre: 2),
        10,
      );
      expect(FarmCalculators.nitrogenFromUrea(2, kgPerBag: 50), 46);
      expect(
        FarmCalculators.fertilizerCost(
          areaAcres: 5,
          bagsPerAcre: 2,
          pricePerBag: 4000,
        ),
        40000,
      );
    });

    test('diesel / irrigation turn cost', () {
      expect(
        FarmCalculators.irrigationTurnCost(
          hours: 4,
          litresPerHour: 3,
          dieselPrice: 280,
        ),
        3360,
      );
    });

    test('break-even yield and expected profit', () {
      expect(
        FarmCalculators.breakEvenMaundPerAcre(
          totalCost: 700000,
          areaAcres: 10,
          pricePerMaund: 7000,
        ),
        10,
      );
      expect(
        FarmCalculators.expectedProfit(
          yieldMaundPerAcre: 40,
          breakEvenMaundPerAcre: 10,
          pricePerMaund: 7000,
          areaAcres: 10,
        ),
        2100000,
      );
    });

    test('batai share in maund and value', () {
      expect(
        FarmCalculators.bataiShareMaund(
          totalYieldMaund: 200,
          sharePercent: 50,
        ),
        100,
      );
      expect(
        FarmCalculators.bataiShareValue(
          totalYieldMaund: 200,
          sharePercent: 50,
          pricePerMaund: 7000,
        ),
        700000,
      );
    });

    test('unit conversions round-trip', () {
      expect(FarmCalculators.areaToAcres(8, 'kanal'), 1);
      expect(FarmCalculators.areaFromAcres(1, 'kanal'), 8);
      expect(FarmCalculators.yieldToMaund(1000, 'kg'), 25);
    });
  });

  group('ExpenseStore money model', () {
    test('totalExpense includes fuel, pest and lease costs', () async {
      final machine = await MachineryStore.add(name: 'T', type: 'Tractor');
      await MachineryStore.addFuel(
        machineId: machine.id,
        date: '01 Mar 2026',
        litres: 40,
        ratePerLitre: 280,
      ); // 11200

      await PestStore.add(
        pestName: 'Aphid',
        severity: 'Medium',
        action: 'Spray',
        date: '02 Mar 2026',
        cost: 3500,
      );

      await LeaseStore.add(
        landlord: 'A',
        fieldName: 'F',
        rent: 60000,
        startDate: '01 Jan 2026',
      );

      expect(await ExpenseStore.totalExpense(), 11200 + 3500 + 60000);
    });
  });
}
