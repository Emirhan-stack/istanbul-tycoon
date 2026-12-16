import '../models/branch.dart';
import '../models/district.dart';
import '../models/employee.dart';
import '../models/job_offer.dart';
import '../models/vehicle.dart';

class BranchRequirement {
  final BusinessType type;
  final int openingCost;
  final int requiredReputationLevel;
  final int requiredCompletedJobs;

  const BranchRequirement({
    required this.type,
    required this.openingCost,
    required this.requiredReputationLevel,
    required this.requiredCompletedJobs,
  });
}

class IstanbulData {
  static const int startingCash = 25000;

  static const List<District> districts = [
    District(
      id: 'kadikoy',
      name: 'Kadıköy',
      latitude: 40.9901,
      longitude: 29.0291,
      demandMultiplier: 1.0,
      dailyRent: 900,
      requiredReputationLevel: 1,
      competitionLabel: 'Orta',
      description: 'Dengeli başlangıç bölgesi, istikrarlı taksi ve kurye talebi.',
    ),
    District(
      id: 'uskudar',
      name: 'Üsküdar',
      latitude: 41.0234,
      longitude: 29.0152,
      demandMultiplier: 0.8,
      dailyRent: 650,
      requiredReputationLevel: 4,
      competitionLabel: 'Düşük',
      description: 'Ucuz kira ve düşük rekabetle güvenli ikinci şube noktası.',
    ),
    District(
      id: 'besiktas',
      name: 'Beşiktaş',
      latitude: 41.0422,
      longitude: 29.0067,
      demandMultiplier: 1.35,
      dailyRent: 1450,
      requiredReputationLevel: 6,
      competitionLabel: 'Yüksek',
      description: 'Çok yüksek müşteri talebi, yoğun trafik ve sert rekabet.',
    ),
  ];

  static District districtById(String id) {
    return districts.firstWhere(
      (d) => d.id == id,
      orElse: () => districts.first,
    );
  }

  static const List<VehicleTemplate> vehicleCatalog = [
    VehicleTemplate(
      templateId: 'old_sedan',
      name: 'Eski Sedan',
      vehicleClass: VehicleClass.taxi,
      price: 12000,
      dailyMaintenance: 200,
      maxDurability: 70,
      capacityBonus: 4,
    ),
    VehicleTemplate(
      templateId: 'courier_moto',
      name: 'Kurye Motoru',
      vehicleClass: VehicleClass.courier,
      price: 8500,
      dailyMaintenance: 150,
      maxDurability: 80,
      capacityBonus: 6,
    ),
    VehicleTemplate(
      templateId: 'new_sedan',
      name: 'Yeni Sedan',
      vehicleClass: VehicleClass.taxi,
      price: 22000,
      dailyMaintenance: 250,
      maxDurability: 95,
      capacityBonus: 7,
    ),
    VehicleTemplate(
      templateId: 'light_van',
      name: 'Hafif Panelvan',
      vehicleClass: VehicleClass.courier,
      price: 26000,
      dailyMaintenance: 320,
      maxDurability: 90,
      capacityBonus: 10,
    ),
    VehicleTemplate(
      templateId: 'compact_suv',
      name: 'Kompakt SUV',
      vehicleClass: VehicleClass.rental,
      price: 38000,
      dailyMaintenance: 400,
      maxDurability: 100,
      capacityBonus: 9,
    ),
  ];

  static OwnedVehicle createStarterVehicle() {
    return const OwnedVehicle(
      id: 'veh_starter_1',
      templateId: 'old_sedan',
      name: 'Eski Sedan',
      vehicleClass: VehicleClass.taxi,
      dailyMaintenance: 200,
      condition: 70,
    );
  }

  static const Map<BusinessType, BranchRequirement> branchRequirements = {
    BusinessType.courier: BranchRequirement(
      type: BusinessType.courier,
      openingCost: 18000,
      requiredReputationLevel: 3,
      requiredCompletedJobs: 2,
    ),
    BusinessType.taxi: BranchRequirement(
      type: BusinessType.taxi,
      openingCost: 28000,
      requiredReputationLevel: 5,
      requiredCompletedJobs: 5,
    ),
    BusinessType.rental: BranchRequirement(
      type: BusinessType.rental,
      openingCost: 42000,
      requiredReputationLevel: 7,
      requiredCompletedJobs: 3,
    ),
  };

  static const List<JobOffer> starterJobs = [
    JobOffer(
      id: 'job_kadikoy_taxi_1',
      type: JobType.taxi,
      districtId: 'kadikoy',
      title: 'Moda - Rıhtım Yolculuğu',
      routeDescription: 'Kadıköy sahil hattında kısa ve hızlı müşteri transferi.',
      targetDurationSeconds: 35,
      baseReward: 1450,
      baseReputation: 45,
    ),
    JobOffer(
      id: 'job_kadikoy_courier_1',
      type: JobType.courier,
      districtId: 'kadikoy',
      title: 'Bahariye Ekspres Paket',
      routeDescription: 'Yoğun ara sokaklardan zamanında teslimat.',
      targetDurationSeconds: 30,
      baseReward: 1150,
      baseReputation: 50,
    ),
    JobOffer(
      id: 'job_kadikoy_rental_1',
      type: JobType.rentalDelivery,
      districtId: 'kadikoy',
      title: 'Fenerbahçe Filo Teslimatı',
      routeDescription: 'Kiralık aracı hasarsız şekilde müşteriye ulaştır.',
      targetDurationSeconds: 40,
      baseReward: 1850,
      baseReputation: 60,
    ),
    JobOffer(
      id: 'job_uskudar_taxi_1',
      type: JobType.taxi,
      districtId: 'uskudar',
      title: 'Kuzguncuk - Meydan Taksi',
      routeDescription: 'Boğaz hattında sakin ama dikkat gerektiren rota.',
      targetDurationSeconds: 35,
      baseReward: 1550,
      baseReputation: 50,
    ),
    JobOffer(
      id: 'job_besiktas_taxi_1',
      type: JobType.taxi,
      districtId: 'besiktas',
      title: 'Barbaros - Ortaköy VIP',
      routeDescription: 'Yoğun trafikte yüksek bahşişli hızlı transfer.',
      targetDurationSeconds: 35,
      baseReward: 1800,
      baseReputation: 70,
    ),
  ];

  static const List<Employee> hiringCandidates = [
    Employee(
      id: 'cand_1',
      name: 'Emre Yılmaz',
      tier: EmployeeTier.rookie,
      speed: 4,
      care: 4,
      hospitality: 3,
      dailySalary: 700,
    ),
    Employee(
      id: 'cand_2',
      name: 'Zeynep Kaya',
      tier: EmployeeTier.experienced,
      speed: 6,
      care: 7,
      hospitality: 6,
      dailySalary: 850,
    ),
    Employee(
      id: 'cand_3',
      name: 'Murat Demir',
      tier: EmployeeTier.experienced,
      speed: 7,
      care: 5,
      hospitality: 7,
      dailySalary: 900,
    ),
    Employee(
      id: 'cand_4',
      name: 'Selin Arslan',
      tier: EmployeeTier.master,
      speed: 9,
      care: 9,
      hospitality: 8,
      dailySalary: 1250,
    ),
  ];

  static List<JobOffer> generateJobs({String? districtFilter}) {
    final targetDistricts = districtFilter == null
        ? districts
        : districts.where((d) => d.id == districtFilter).toList();
    final List<JobOffer> list = [];

    for (final d in targetDistricts) {
      final mult = d.demandMultiplier;
      list.addAll([
        JobOffer(
          id: 'dyn_${d.id}_taxi',
          type: JobType.taxi,
          districtId: d.id,
          title: '${d.name} Sahil - Meydan Taksi',
          routeDescription: '${d.name} merkez hattında hızlı yolcu transferi.',
          targetDurationSeconds: 28,
          baseReward: (1450 * mult).round(),
          baseReputation: (45 * mult).round(),
        ),
        JobOffer(
          id: 'dyn_${d.id}_courier',
          type: JobType.courier,
          districtId: d.id,
          title: '${d.name} Ekspres Kurye',
          routeDescription: 'Yoğun ara sokaklarda zamanında paket teslimi.',
          targetDurationSeconds: 25,
          baseReward: (1150 * mult).round(),
          baseReputation: (50 * mult).round(),
        ),
        JobOffer(
          id: 'dyn_${d.id}_rental',
          type: JobType.rentalDelivery,
          districtId: d.id,
          title: '${d.name} Filo Araç Teslimatı',
          routeDescription: 'Kiralık aracı hasarsız şekilde müşteriye ulaştır.',
          targetDurationSeconds: 32,
          baseReward: (1850 * mult).round(),
          baseReputation: (60 * mult).round(),
        ),
      ]);
    }
    return list;
  }
}
