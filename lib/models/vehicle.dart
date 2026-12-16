enum VehicleClass {
  taxi('Taksi / Bireysel'),
  courier('Kurye'),
  rental('Kiralama / VIP');

  final String label;
  const VehicleClass(this.label);
}

class VehicleTemplate {
  final String templateId;
  final String name;
  final VehicleClass vehicleClass;
  final int price;
  final int dailyMaintenance;
  final int maxDurability;
  final int capacityBonus;

  const VehicleTemplate({
    required this.templateId,
    required this.name,
    required this.vehicleClass,
    required this.price,
    required this.dailyMaintenance,
    required this.maxDurability,
    required this.capacityBonus,
  });
}

class OwnedVehicle {
  final String id;
  final String templateId;
  final String name;
  final VehicleClass vehicleClass;
  final int dailyMaintenance;
  final int condition; // 0..100
  final String? assignedBranchId;

  const OwnedVehicle({
    required this.id,
    required this.templateId,
    required this.name,
    required this.vehicleClass,
    required this.dailyMaintenance,
    required this.condition,
    this.assignedBranchId,
  });

  bool get needsMaintenance => condition < 40;

  OwnedVehicle copyWith({
    int? condition,
    String? assignedBranchId,
    bool clearBranch = false,
  }) {
    return OwnedVehicle(
      id: id,
      templateId: templateId,
      name: name,
      vehicleClass: vehicleClass,
      dailyMaintenance: dailyMaintenance,
      condition: (condition ?? this.condition).clamp(0, 100),
      assignedBranchId:
          clearBranch ? null : (assignedBranchId ?? this.assignedBranchId),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'name': name,
        'vehicleClass': vehicleClass.name,
        'dailyMaintenance': dailyMaintenance,
        'condition': condition,
        'assignedBranchId': assignedBranchId,
      };

  factory OwnedVehicle.fromJson(Map<String, dynamic> json) {
    return OwnedVehicle(
      id: json['id'] as String,
      templateId: json['templateId'] as String,
      name: json['name'] as String,
      vehicleClass: VehicleClass.values.byName(json['vehicleClass'] as String),
      dailyMaintenance: json['dailyMaintenance'] as int,
      condition: json['condition'] as int,
      assignedBranchId: json['assignedBranchId'] as String?,
    );
  }
}
