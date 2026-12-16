import 'package:flutter_test/flutter_test.dart';
import 'package:istanbul_tycoon/data/istanbul_data.dart';
import 'package:istanbul_tycoon/models/branch.dart';
import 'package:istanbul_tycoon/models/employee.dart';
import 'package:istanbul_tycoon/models/game_state.dart';
import 'package:istanbul_tycoon/models/vehicle.dart';
import 'package:istanbul_tycoon/services/economy_engine.dart';

void main() {
  group('EconomyEngine', () {
    test('Kadıköy kurye şubesi 2 araç ve 2 çalışanla pozitif net kâr üretir', () {
      const branch = Branch(
        id: 'b1',
        districtId: 'kadikoy',
        type: BusinessType.courier,
      );
      const vehicles = [
        OwnedVehicle(
          id: 'v1',
          templateId: 'courier_moto',
          name: 'Kurye Motoru',
          vehicleClass: VehicleClass.courier,
          dailyMaintenance: 250,
          condition: 90,
          assignedBranchId: 'b1',
        ),
        OwnedVehicle(
          id: 'v2',
          templateId: 'courier_moto',
          name: 'Kurye Motoru',
          vehicleClass: VehicleClass.courier,
          dailyMaintenance: 250,
          condition: 90,
          assignedBranchId: 'b1',
        ),
      ];
      const employees = [
        Employee(
          id: 'e1',
          name: 'Aday 1',
          tier: EmployeeTier.experienced,
          speed: 6,
          care: 6,
          hospitality: 6,
          dailySalary: 800,
          assignedBranchId: 'b1',
        ),
        Employee(
          id: 'e2',
          name: 'Aday 2',
          tier: EmployeeTier.experienced,
          speed: 6,
          care: 6,
          hospitality: 6,
          dailySalary: 800,
          assignedBranchId: 'b1',
        ),
      ];

      final forecast = EconomyEngine.forecastBranch(
        branch: branch,
        allVehicles: vehicles,
        allEmployees: employees,
        reputationLevel: 3,
      );

      expect(forecast.completedJobs, greaterThan(0));
      expect(forecast.rentExpense, 900);
      expect(forecast.salaryExpense, 1600);
      expect(forecast.maintenanceExpense, 500);
      expect(forecast.netProfit, greaterThan(0));
    });

    test('Zamanında ve hasarsız sürüş ekstra para ve itibar kazandırır', () {
      final job = IstanbulData.starterJobs.first;
      final clean = EconomyEngine.calculateDrivingResult(
        job: job,
        elapsedSeconds: job.targetDurationSeconds - 5,
        collisions: 0,
      );
      final bumpy = EconomyEngine.calculateDrivingResult(
        job: job,
        elapsedSeconds: job.targetDurationSeconds + 10,
        collisions: 2,
      );

      expect(clean.cashEarned, greaterThan(bumpy.cashEarned));
      expect(clean.reputationEarned, greaterThan(bumpy.reputationEarned));
    });

    test('Çevrimdışı kazanç şube yoksa 0 döner', () {
      final now = DateTime.now();
      final state = GameState(
        cash: 25000,
        reputationPoints: 0,
        completedTaxiJobs: 0,
        completedCourierJobs: 0,
        completedRentalJobs: 0,
        vehicles: [IstanbulData.createStarterVehicle()],
        employees: const [],
        branches: const [],
        lastActiveAt: now.subtract(const Duration(hours: 2)),
      );

      expect(EconomyEngine.simulateOfflineProfit(state: state, now: now), 0);
    });
  });
}
