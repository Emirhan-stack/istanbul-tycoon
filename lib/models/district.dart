class District {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double demandMultiplier;
  final int dailyRent;
  final int requiredReputationLevel;
  final String competitionLabel;
  final String description;

  const District({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.demandMultiplier,
    required this.dailyRent,
    required this.requiredReputationLevel,
    required this.competitionLabel,
    required this.description,
  });
}
