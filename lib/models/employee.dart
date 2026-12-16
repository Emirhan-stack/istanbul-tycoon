enum EmployeeTier {
  rookie('Acemi'),
  experienced('Deneyimli'),
  master('Usta');

  final String label;
  const EmployeeTier(this.label);
}

class Employee {
  final String id;
  final String name;
  final EmployeeTier tier;
  final int speed; // 1..10
  final int care; // 1..10
  final int hospitality; // 1..10
  final int dailySalary;
  final String? assignedBranchId;

  const Employee({
    required this.id,
    required this.name,
    required this.tier,
    required this.speed,
    required this.care,
    required this.hospitality,
    required this.dailySalary,
    this.assignedBranchId,
  });

  Employee copyWith({
    int? dailySalary,
    String? assignedBranchId,
    bool clearBranch = false,
  }) {
    return Employee(
      id: id,
      name: name,
      tier: tier,
      speed: speed,
      care: care,
      hospitality: hospitality,
      dailySalary: dailySalary ?? this.dailySalary,
      assignedBranchId:
          clearBranch ? null : (assignedBranchId ?? this.assignedBranchId),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tier': tier.name,
        'speed': speed,
        'care': care,
        'hospitality': hospitality,
        'dailySalary': dailySalary,
        'assignedBranchId': assignedBranchId,
      };

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as String,
      name: json['name'] as String,
      tier: EmployeeTier.values.byName(json['tier'] as String),
      speed: json['speed'] as int,
      care: json['care'] as int,
      hospitality: json['hospitality'] as int,
      dailySalary: json['dailySalary'] as int,
      assignedBranchId: json['assignedBranchId'] as String?,
    );
  }
}
