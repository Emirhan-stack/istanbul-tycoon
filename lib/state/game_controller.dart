import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/istanbul_data.dart';
import '../models/branch.dart';
import '../models/employee.dart';
import '../models/game_state.dart';
import '../models/job_offer.dart';
import '../models/vehicle.dart';
import '../services/economy_engine.dart';

final gameControllerProvider =
    NotifierProvider<GameController, GameState>(GameController.new);

class GameController extends Notifier<GameState> {
  static const _storageKey = 'istanbul_tycoon_save_v1';

  @override
  GameState build() {
    _loadSavedState();
    return GameState(
      cash: IstanbulData.startingCash,
      reputationPoints: 0,
      completedTaxiJobs: 0,
      completedCourierJobs: 0,
      completedRentalJobs: 0,
      vehicles: [IstanbulData.createStarterVehicle()],
      employees: const [],
      branches: const [],
      lastActiveAt: DateTime.now(),
    );
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      var loaded = GameState.fromJson(decoded);
      final now = DateTime.now();
      final offlineProfit = EconomyEngine.simulateOfflineProfit(
        state: loaded,
        now: now,
      );
      loaded = loaded.copyWith(
        cash: loaded.cash + offlineProfit,
        lastActiveAt: now,
        lastOfflineNetProfit: offlineProfit,
      );
      state = loaded;
      await _persist();
    } catch (_) {
      // Bozuk kayıt varsa başlangıç durumu korunur.
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final updated = state.copyWith(lastActiveAt: DateTime.now());
    state = updated;
    await prefs.setString(_storageKey, jsonEncode(updated.toJson()));
  }

  void completeDrivingJob(DrivingResult result) {
    final vehicles = [...state.vehicles];
    if (vehicles.isNotEmpty) {
      final damage = 3 + (result.collisions * 5);
      vehicles[0] = vehicles[0].copyWith(
        condition: vehicles[0].condition - damage,
      );
    }

    state = state.copyWith(
      cash: state.cash + result.cashEarned,
      reputationPoints: state.reputationPoints + result.reputationEarned,
      completedTaxiJobs: result.job.type == JobType.taxi
          ? state.completedTaxiJobs + 1
          : state.completedTaxiJobs,
      completedCourierJobs: result.job.type == JobType.courier
          ? state.completedCourierJobs + 1
          : state.completedCourierJobs,
      completedRentalJobs: result.job.type == JobType.rentalDelivery
          ? state.completedRentalJobs + 1
          : state.completedRentalJobs,
      vehicles: vehicles,
    );
    _persist();
  }

  String? buyVehicle(VehicleTemplate template) {
    if (state.cash < template.price) {
      return 'Yetersiz bakiye (${template.price} ₺ gerekli).';
    }
    final newVehicle = OwnedVehicle(
      id: 'veh_${DateTime.now().millisecondsSinceEpoch}',
      templateId: template.templateId,
      name: template.name,
      vehicleClass: template.vehicleClass,
      dailyMaintenance: template.dailyMaintenance,
      condition: template.maxDurability,
    );
    state = state.copyWith(
      cash: state.cash - template.price,
      vehicles: [...state.vehicles, newVehicle],
    );
    _persist();
    return null;
  }

  String? repairVehicle(String vehicleId) {
    final idx = state.vehicles.indexWhere((v) => v.id == vehicleId);
    if (idx == -1) return 'Araç bulunamadı.';
    final vehicle = state.vehicles[idx];
    final cost = EconomyEngine.repairCost(vehicle);
    if (cost == 0) return 'Araç zaten %100 durumda.';
    if (state.cash < cost) return 'Bakım için $cost ₺ gerekiyor.';

    final updated = [...state.vehicles];
    updated[idx] = vehicle.copyWith(condition: 100);
    state = state.copyWith(cash: state.cash - cost, vehicles: updated);
    _persist();
    return null;
  }

  String? assignVehicleToBranch(String vehicleId, String? branchId) {
    final idx = state.vehicles.indexWhere((v) => v.id == vehicleId);
    if (idx == -1) return 'Araç bulunamadı.';
    final updated = [...state.vehicles];
    updated[idx] = branchId == null
        ? updated[idx].copyWith(clearBranch: true)
        : updated[idx].copyWith(assignedBranchId: branchId);
    state = state.copyWith(vehicles: updated);
    _persist();
    return null;
  }

  String? openBranch({
    required String districtId,
    required BusinessType type,
  }) {
    final district = IstanbulData.districtById(districtId);
    if (state.reputationLevel < district.requiredReputationLevel) {
      return '${district.name} için İtibar Sv. ${district.requiredReputationLevel} gerekli.';
    }

    final req = IstanbulData.branchRequirements[type]!;
    if (state.reputationLevel < req.requiredReputationLevel) {
      return '${type.label} için İtibar Sv. ${req.requiredReputationLevel} gerekli.';
    }

    final completedCount = switch (type) {
      BusinessType.courier => state.completedCourierJobs,
      BusinessType.taxi => state.completedTaxiJobs,
      BusinessType.rental => state.completedRentalJobs,
    };
    if (completedCount < req.requiredCompletedJobs) {
      return 'En az ${req.requiredCompletedJobs} ilgili sürüş görevi tamamlamalısın.';
    }

    if (state.cash < req.openingCost) {
      return 'Açılış için ${req.openingCost} ₺ gerekli.';
    }

    final branch = Branch(
      id: 'branch_${DateTime.now().millisecondsSinceEpoch}',
      districtId: districtId,
      type: type,
    );
    state = state.copyWith(
      cash: state.cash - req.openingCost,
      branches: [...state.branches, branch],
    );
    _persist();
    return null;
  }

  String? hireEmployee(Employee candidate, String branchId) {
    const hiringFee = 500;
    if (state.cash < hiringFee) {
      return 'İşe alım masrafı ($hiringFee ₺) için bakiye yetersiz.';
    }
    final hired = Employee(
      id: 'emp_${DateTime.now().millisecondsSinceEpoch}',
      name: candidate.name,
      tier: candidate.tier,
      speed: candidate.speed,
      care: candidate.care,
      hospitality: candidate.hospitality,
      dailySalary: candidate.dailySalary,
      assignedBranchId: branchId,
    );
    state = state.copyWith(
      cash: state.cash - hiringFee,
      employees: [...state.employees, hired],
    );
    _persist();
    return null;
  }

  void upgradeBranch(String branchId) {
    final idx = state.branches.indexWhere((b) => b.id == branchId);
    if (idx == -1) return;
    final branch = state.branches[idx];
    final cost = branch.level * 10000;
    if (state.cash < cost) return;

    final updated = [...state.branches];
    updated[idx] = branch.copyWith(level: branch.level + 1);
    state = state.copyWith(cash: state.cash - cost, branches: updated);
    _persist();
  }

  void updateSalaryPolicy(String branchId, SalaryPolicy policy) {
    final idx = state.branches.indexWhere((b) => b.id == branchId);
    if (idx == -1) return;
    final updated = [...state.branches];
    updated[idx] = updated[idx].copyWith(salaryPolicy: policy);
    state = state.copyWith(branches: updated);
    _persist();
  }

  void fireEmployee(String employeeId) {
    state = state.copyWith(
      employees: state.employees.where((e) => e.id != employeeId).toList(),
    );
    _persist();
  }

  String? moveBranch(String branchId, String newDistrictId) {
    final district = IstanbulData.districtById(newDistrictId);
    if (state.reputationLevel < district.requiredReputationLevel) {
      return '${district.name} için İtibar Sv. ${district.requiredReputationLevel} gerekli.';
    }
    const moveCost = 4000;
    if (state.cash < moveCost) {
      return 'Taşıma bedeli ($moveCost ₺) için bakiye yetersiz.';
    }
    final idx = state.branches.indexWhere((b) => b.id == branchId);
    if (idx == -1) return 'Şube bulunamadı.';

    final updated = [...state.branches];
    updated[idx] = updated[idx].copyWith(districtId: newDistrictId);
    state = state.copyWith(cash: state.cash - moveCost, branches: updated);
    _persist();
    return null;
  }

  void closeBranch(String branchId) {
    final idx = state.branches.indexWhere((b) => b.id == branchId);
    if (idx == -1) return;
    final branch = state.branches[idx];
    final req = IstanbulData.branchRequirements[branch.type]!;
    final refund = (req.openingCost * 0.5).round();

    final updatedVehicles = state.vehicles
        .map((v) => v.assignedBranchId == branchId
            ? v.copyWith(clearBranch: true)
            : v)
        .toList();
    final updatedEmployees = state.employees
        .map((e) => e.assignedBranchId == branchId
            ? e.copyWith(clearBranch: true)
            : e)
        .toList();

    state = state.copyWith(
      cash: state.cash + refund,
      branches: state.branches.where((b) => b.id != branchId).toList(),
      vehicles: updatedVehicles,
      employees: updatedEmployees,
    );
    _persist();
  }

  /// Test ve hızlı oynanış için 1 oyun günü simüle eder.
  int simulateOneDay() {
    final net = EconomyEngine.totalDailyNetProfit(state);
    state = state.copyWith(cash: state.cash + net);
    _persist();
    return net;
  }

  void clearOfflineBanner() {
    state = state.copyWith(lastOfflineNetProfit: 0);
  }
}
