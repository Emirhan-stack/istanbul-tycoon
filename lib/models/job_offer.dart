enum JobType {
  taxi('Taksi Yolculuğu'),
  courier('Kurye Teslimatı'),
  rentalDelivery('Kiralık Araç Teslimi');

  final String label;
  const JobType(this.label);
}

class JobOffer {
  final String id;
  final JobType type;
  final String districtId;
  final String title;
  final String routeDescription;
  final int targetDurationSeconds;
  final int baseReward;
  final int baseReputation;

  const JobOffer({
    required this.id,
    required this.type,
    required this.districtId,
    required this.title,
    required this.routeDescription,
    required this.targetDurationSeconds,
    required this.baseReward,
    required this.baseReputation,
  });
}

class DrivingResult {
  final JobOffer job;
  final int elapsedSeconds;
  final int collisions;
  final int cashEarned;
  final int reputationEarned;

  const DrivingResult({
    required this.job,
    required this.elapsedSeconds,
    required this.collisions,
    required this.cashEarned,
    required this.reputationEarned,
  });
}
