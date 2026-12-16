import '../data/istanbul_data.dart';
import '../models/branch.dart';
import '../models/employee.dart';
import '../models/game_state.dart';
import '../models/job_offer.dart';
import '../models/vehicle.dart';

class BranchDailyForecast {
  final int dailyDemand;
  final int dailyCapacity;
  final int completedJobs;
  final int estimatedRevenue;
  final int salaryExpense;
  final int maintenanceExpense;
  final int rentExpense;

  const BranchDailyForecast({
    required this.dailyDemand,
    required this.dailyCapacity,
    required this.completedJobs,
    required this.estimatedRevenue,
    required this.salaryExpense,
    required this.maintenanceExpense,
    required this.rentExpense,
  });

  int get totalExpense => salaryExpense + maintenanceExpense + rentExpense;
  int get netProfit => estimatedRevenue - totalExpense;
}

class EconomyEngine {
  static int averageRevenuePerJob(BusinessType type) {
    switch (type) {
      case BusinessType.courier:
        return 450;
      case BusinessType.taxi:
        return 620;
      case BusinessType.rental:
        return 950;
    }
  }

  static BranchDailyForecast forecastBranch({
    required Branch branch,
    required List<OwnedVehicle> allVehicles,
    required List<Employee> allEmployees,
    required int reputationLevel,
  }) {
    final district = IstanbulData.districtById(branch.districtId);
    final branchVehicles =
        allVehicles.where((v) => v.assignedBranchId == branch.id).toList();
    final branchEmployees =
        allEmployees.where((e) => e.assignedBranchId == branch.id).toList();

    final baseDemand = 10 + (branch.level * 3) + (reputationLevel * 2);
    final dailyDemand = (baseDemand * district.demandMultiplier).round();

    // Kapasite hem aktif araçlara hem çalışanlara bağlıdır.
    final activePairs = branchVehicles.length < branchEmployees.length
        ? branchVehicles.length
        : branchEmployees.length;

    int dailyCapacity = 0;
    if (activePairs > 0) {
      final avgSpeed = branchEmployees.fold<int>(0, (s, e) => s + e.speed) /
          branchEmployees.length;
      final levelBonus = (branch.level - 1) * 2;
      dailyCapacity = (activePairs * (5 + (avgSpeed * 0.25))).round() + levelBonus;
    }

    final completedJobs =
        dailyDemand < dailyCapacity ? dailyDemand : dailyCapacity;

    final avgHospitality = branchEmployees.isEmpty
        ? 0.0
        : branchEmployees.fold<int>(0, (s, e) => s + e.hospitality) /
            branchEmployees.length;
    final tipMultiplier = 1.0 + (avgHospitality * 0.015);
    final baseUnitRevenue = averageRevenuePerJob(branch.type);
    final estimatedRevenue =
        (completedJobs * baseUnitRevenue * tipMultiplier).round();

    final rawSalaries =
        branchEmployees.fold<int>(0, (sum, e) => sum + e.dailySalary);
    final salaryExpense = (rawSalaries * branch.salaryPolicy.multiplier).round();

    final maintenanceExpense =
        branchVehicles.fold<int>(0, (sum, v) => sum + v.dailyMaintenance);

    final rentExpense = district.dailyRent;

    return BranchDailyForecast(
      dailyDemand: dailyDemand,
      dailyCapacity: dailyCapacity,
      completedJobs: completedJobs,
      estimatedRevenue: estimatedRevenue,
      salaryExpense: salaryExpense,
      maintenanceExpense: maintenanceExpense,
      rentExpense: rentExpense,
    );
  }

  static int totalDailyNetProfit(GameState state) {
    return state.branches.fold<int>(0, (sum, branch) {
      final f = forecastBranch(
        branch: branch,
        allVehicles: state.vehicles,
        allEmployees: state.employees,
        reputationLevel: state.reputationLevel,
      );
      return sum + f.netProfit;
    });
  }

  /// Çevrimdışı geçen süreyi oyun günü oranına çevirir (1 gerçek saat = 0.25 oyun günü, max 2 gün).
  static int simulateOfflineProfit({
    required GameState state,
    required DateTime now,
  }) {
    if (state.branches.isEmpty) return 0;
    final elapsedMinutes = now.difference(state.lastActiveAt).inMinutes;
    if (elapsedMinutes < 5) return 0;

    final simulatedDays = (elapsedMinutes / 240.0).clamp(0.0, 2.0);
    final dailyNet = totalDailyNetProfit(state);
    return (dailyNet * simulatedDays).round();
  }

  static DrivingResult calculateDrivingResult({
    required JobOffer job,
    required int elapsedSeconds,
    required int collisions,
  }) {
    final onTime = elapsedSeconds <= job.targetDurationSeconds;
    final timeBonusMultiplier = onTime ? 1.2 : 0.95;
    final collisionPenalty = collisions * 120;
    final rawCash = (job.baseReward * timeBonusMultiplier).round() - collisionPenalty;
    final safeCash = rawCash < (job.baseReward * 0.4).round()
        ? (job.baseReward * 0.4).round()
        : rawCash;

    final repBonus = (onTime ? 15 : 0) + (collisions == 0 ? 20 : 0);
    final repPenalty = collisions * 5;
    final totalRep = (job.baseReputation + repBonus - repPenalty).clamp(10, 150);

    return DrivingResult(
      job: job,
      elapsedSeconds: elapsedSeconds,
      collisions: collisions,
      cashEarned: safeCash,
      reputationEarned: totalRep,
    );
  }

  static int repairCost(OwnedVehicle vehicle) {
    final missing = 100 - vehicle.condition;
    return missing * 12;
  }
}
