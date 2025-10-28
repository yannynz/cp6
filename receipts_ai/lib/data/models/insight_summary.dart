class InsightSummary {
  const InsightSummary({
    required this.points,
    required this.recommendation,
  });

  factory InsightSummary.empty() => const InsightSummary(points: [], recommendation: '');

  factory InsightSummary.fromMap(Map<String, dynamic> map) {
    final rawPoints = map['points'];
    return InsightSummary(
      points: rawPoints is List ? rawPoints.cast<String>() : <String>[],
      recommendation: map['recommendation'] as String? ?? '',
    );
  }

  final List<String> points;
  final String recommendation;

  Map<String, dynamic> toMap() => {
        'points': points,
        'recommendation': recommendation,
      };
}
