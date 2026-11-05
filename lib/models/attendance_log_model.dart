class AttendanceLog {
  final String id;
  final String employeeCode;
  final String type; // 'check_in' | 'check_out'
  final DateTime timestamp;
  final double confidence;
  final bool synced;

  const AttendanceLog({
    required this.id,
    required this.employeeCode,
    required this.type,
    required this.timestamp,
    required this.confidence,
    this.synced = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employee_code': employeeCode,
      'type': type,
      'timestamp': timestamp.toIso8601String(),
      'confidence': confidence,
      'synced': synced ? 1 : 0,
    };
  }

  factory AttendanceLog.fromMap(Map<String, dynamic> map) {
    return AttendanceLog(
      id: map['id'] as String,
      employeeCode: map['employee_code'] as String,
      type: map['type'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      synced: (map['synced'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'id': id,
      'employee_code': employeeCode,
      'type': type,
      'timestamp': timestamp.toIso8601String(),
      'confidence': confidence,
    };
  }
}
