class AttendanceReport {
  const AttendanceReport({
    required this.summary,
    required this.days,
  });

  final AttendanceSummary summary;
  final List<AttendanceDay> days;

  factory AttendanceReport.fromJson(Map<String, dynamic> json) {
    final summaryMap = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawDays = json['days'] is List ? json['days'] as List : const [];

    return AttendanceReport(
      summary: AttendanceSummary.fromJson(summaryMap),
      days: rawDays
          .whereType<Map<String, dynamic>>()
          .map(AttendanceDay.fromJson)
          .toList(),
    );
  }
}

class AttendanceSummary {
  const AttendanceSummary({
    this.presentDays = 0,
    this.absentDays = 0,
    this.vacationDays = 0,
    this.latenessMinutes = 0,
    this.earlyLeaveMinutes = 0,
    this.overtimeMinutes = 0,
    this.totalWorkMinutes = 0,
  });

  final int presentDays;
  final int absentDays;
  final int vacationDays;
  final int latenessMinutes;
  final int earlyLeaveMinutes;
  final int overtimeMinutes;
  final int totalWorkMinutes;

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) =>
      AttendanceSummary(
        presentDays: _toInt(json['presentDays']),
        absentDays: _toInt(json['absentDays']),
        vacationDays: _toInt(json['vacationDays']),
        latenessMinutes: _toInt(json['latenessMinutes']),
        earlyLeaveMinutes: _toInt(json['earlyLeaveMinutes']),
        overtimeMinutes: _toInt(json['overtimeMinutes']),
        totalWorkMinutes: _toInt(json['totalWorkMinutes']),
      );
}

class AttendanceDay {
  const AttendanceDay({
    required this.dayDate,
    required this.dayStatus,
    this.inTime,
    this.outTime,
    this.latenessMinutes = 0,
    this.earlyLeaveMinutes = 0,
    this.overtimeMinutes = 0,
    this.totalWorkMinutes = 0,
    this.entries = const [],
  });

  final String dayDate;
  final String dayStatus;
  final String? inTime;
  final String? outTime;
  final int latenessMinutes;
  final int earlyLeaveMinutes;
  final int overtimeMinutes;
  final int totalWorkMinutes;
  final List<AttendanceDayEntry> entries;

  factory AttendanceDay.fromJson(Map<String, dynamic> json) {
    final rawEntries =
        json['entries'] is List ? json['entries'] as List : const [];
    return AttendanceDay(
      dayDate: json['dayDate']?.toString() ?? '',
      dayStatus: json['dayStatus']?.toString() ?? '',
      inTime: _nonEmpty(json['inTime']),
      outTime: _nonEmpty(json['outTime']),
      latenessMinutes: _toInt(json['latenessMinutes']),
      earlyLeaveMinutes: _toInt(json['earlyLeaveMinutes']),
      overtimeMinutes: _toInt(json['overtimeMinutes']),
      totalWorkMinutes: _toInt(json['totalWorkMinutes']),
      entries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(AttendanceDayEntry.fromJson)
          .toList(),
    );
  }
}

class AttendanceDayEntry {
  const AttendanceDayEntry({
    this.inTime,
    this.outTime,
  });

  final String? inTime;
  final String? outTime;

  factory AttendanceDayEntry.fromJson(Map<String, dynamic> json) =>
      AttendanceDayEntry(
        inTime: _nonEmpty(json['approvedInTime'] ?? json['inTime']),
        outTime: _nonEmpty(json['approvedOutTime'] ?? json['outTime']),
      );
}

int _toInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String? _nonEmpty(Object? value) {
  final str = value?.toString().trim();
  return (str == null || str.isEmpty) ? null : str;
}
