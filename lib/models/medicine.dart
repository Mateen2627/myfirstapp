class Medicine {
  String name;
  String dosage;
  String time;
  String frequency;
  bool isTaken;
  String takenDate;

  Medicine({
    required this.name,
    required this.dosage,
    required this.time,
    required this.frequency,
    this.isTaken = false,
    this.takenDate = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'dosage': dosage,
      'time': time,
      'frequency': frequency,
      'isTaken': isTaken,
      'takenDate': takenDate,
    };
  }

  factory Medicine.fromJson(Map<String, dynamic> json) {
    return Medicine(
      name: json['name'] ?? '',
      dosage: json['dosage'] ?? '',
      time: json['time'] ?? '',
      frequency: json['frequency'] ?? 'Every day',
      isTaken: json['isTaken'] ?? false,
      takenDate: json['takenDate'] ?? '',
    );
  }
}