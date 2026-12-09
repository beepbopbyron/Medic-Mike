enum DemoAcuity { red, yellow, blue, none }

class DemoAlarm {
  const DemoAlarm({
    required this.patient,
    required this.intervention,
    required this.score,
    required this.acuity,
  });

  final String patient;
  final String intervention;
  final double score;
  final DemoAcuity acuity;

  factory DemoAlarm.fromJson(Map<String, dynamic> json) {
    return DemoAlarm(
      patient: json['patient'] as String,
      intervention: json['intervention'] as String,
      score: (json['score'] as num).toDouble(),
      acuity: DemoAcuity.values.byName(json['acuity'] as String),
    );
  }
}
