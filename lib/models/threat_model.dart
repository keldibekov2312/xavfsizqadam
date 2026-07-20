class ThreatModel {
  final String title;
  final String description;
  final int risk;
  final bool fixed;
  final String action;

  const ThreatModel({
    required this.title,
    required this.description,
    required this.risk,
    required this.fixed,
    required this.action,
  });
}