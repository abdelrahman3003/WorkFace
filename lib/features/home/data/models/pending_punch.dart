class PendingPunch {
  const PendingPunch({
    required this.id,
    required this.employeeId,
    required this.timestamp,
  });

  final String id;
  final int employeeId;
  final DateTime timestamp;

  factory PendingPunch.fromJson(Map<String, dynamic> json) => PendingPunch(
        id: json['id'] as String,
        employeeId: (json['employeeId'] as num).toInt(),
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'timestamp': timestamp.toIso8601String(),
      };
}
