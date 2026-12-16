enum BusinessType {
  courier('Kurye Şubesi'),
  taxi('Taksi Durağı'),
  rental('Araç Kiralama');

  final String label;
  const BusinessType(this.label);
}

enum SalaryPolicy {
  low('Düşük (-%10)', 0.9),
  standard('Standart', 1.0),
  bonus('Primli (+%15)', 1.15);

  final String label;
  final double multiplier;
  const SalaryPolicy(this.label, this.multiplier);
}

class Branch {
  final String id;
  final String districtId;
  final BusinessType type;
  final int level;
  final SalaryPolicy salaryPolicy;

  const Branch({
    required this.id,
    required this.districtId,
    required this.type,
    this.level = 1,
    this.salaryPolicy = SalaryPolicy.standard,
  });

  Branch copyWith({
    String? districtId,
    int? level,
    SalaryPolicy? salaryPolicy,
  }) {
    return Branch(
      id: id,
      districtId: districtId ?? this.districtId,
      type: type,
      level: level ?? this.level,
      salaryPolicy: salaryPolicy ?? this.salaryPolicy,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'districtId': districtId,
        'type': type.name,
        'level': level,
        'salaryPolicy': salaryPolicy.name,
      };

  factory Branch.fromJson(Map<String, dynamic> json) {
    return Branch(
      id: json['id'] as String,
      districtId: json['districtId'] as String,
      type: BusinessType.values.byName(json['type'] as String),
      level: json['level'] as int? ?? 1,
      salaryPolicy: SalaryPolicy.values
          .byName(json['salaryPolicy'] as String? ?? 'standard'),
    );
  }
}
