class DoseLog {
  final String id;
  final int slotNumber;
  final String medicineName;
  final String status; // 'taken', 'missed', or 'refill_alert'
  final DateTime timestamp;

  const DoseLog({
    required this.id,
    required this.slotNumber,
    required this.medicineName,
    required this.status,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'slotNumber': slotNumber,
      'medicineName': medicineName,
      'status': status,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory DoseLog.fromJson(Map<String, dynamic> json) {
    return DoseLog(
      id: json['id'] ?? '',
      slotNumber: json['slotNumber'] ?? 1,
      medicineName: json['medicineName'] ?? 'Medicine',
      status: json['status'] ?? 'taken',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
    );
  }
}