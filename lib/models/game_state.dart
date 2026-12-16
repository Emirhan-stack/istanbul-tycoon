import 'branch.dart';
import 'employee.dart';
import 'vehicle.dart';

class GameState {
  final int cash;
  final int reputationPoints;
  final int completedTaxiJobs;
  final int completedCourierJobs;
  final int completedRentalJobs;
  final List<OwnedVehicle> vehicles;
  final List<Employee> employees;
  final List<Branch> branches;
  final DateTime lastActiveAt;
  final int lastOfflineNetProfit;

  const GameState({
    required this.cash,
    required this.reputationPoints,
    required this.completedTaxiJobs,
    required this.completedCourierJobs,
    required this.completedRentalJobs,
    required this.vehicles,
    required this.employees,
    required this.branches,
    required this.lastActiveAt,
    this.lastOfflineNetProfit = 0,
  });

  /// Her 100 itibar puanı bir seviye artışı sağlar (başlangıç Sv. 1).
  int get reputationLevel => 1 + (reputationPoints ~/ 100);

  int get reputationProgressInLevel => reputationPoints % 100;

  GameState copyWith({
    int? cash,
    int? reputationPoints,
    int? completedTaxiJobs,
    int? completedCourierJobs,
    int? completedRentalJobs,
    List<OwnedVehicle>? vehicles,
    List<Employee>? employees,
    List<Branch>? branches,
    DateTime? lastActiveAt,
    int? lastOfflineNetProfit,
  }) {
    return GameState(
      cash: cash ?? this.cash,
      reputationPoints: reputationPoints ?? this.reputationPoints,
      completedTaxiJobs: completedTaxiJobs ?? this.completedTaxiJobs,
      completedCourierJobs: completedCourierJobs ?? this.completedCourierJobs,
      completedRentalJobs: completedRentalJobs ?? this.completedRentalJobs,
      vehicles: vehicles ?? this.vehicles,
      employees: employees ?? this.employees,
      branches: branches ?? this.branches,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      lastOfflineNetProfit: lastOfflineNetProfit ?? this.lastOfflineNetProfit,
    );
  }

  Map<String, dynamic> toJson() => {
        'cash': cash,
        'reputationPoints': reputationPoints,
        'completedTaxiJobs': completedTaxiJobs,
        'completedCourierJobs': completedCourierJobs,
        'completedRentalJobs': completedRentalJobs,
        'vehicles': vehicles.map((v) => v.toJson()).toList(),
        'employees': employees.map((e) => e.toJson()).toList(),
        'branches': branches.map((b) => b.toJson()).toList(),
        'lastActiveAt': lastActiveAt.toIso8601String(),
      };

  factory GameState.fromJson(Map<String, dynamic> json) {
    return GameState(
      cash: json['cash'] as int,
      reputationPoints: json['reputationPoints'] as int,
      completedTaxiJobs: json['completedTaxiJobs'] as int? ?? 0,
      completedCourierJobs: json['completedCourierJobs'] as int? ?? 0,
      completedRentalJobs: json['completedRentalJobs'] as int? ?? 0,
      vehicles: (json['vehicles'] as List<dynamic>)
          .map((e) => OwnedVehicle.fromJson(e as Map<String, dynamic>))
          .toList(),
      employees: (json['employees'] as List<dynamic>)
          .map((e) => Employee.fromJson(e as Map<String, dynamic>))
          .toList(),
      branches: (json['branches'] as List<dynamic>)
          .map((e) => Branch.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastActiveAt: DateTime.parse(json['lastActiveAt'] as String),
    );
  }
}
