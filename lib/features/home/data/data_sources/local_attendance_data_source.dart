import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalAttendanceDataSource {
  LocalAttendanceDataSource({SharedPreferences? preferences})
      : _preferences = preferences;

  static const _key = 'local_attendance_records';
  final SharedPreferences? _preferences;

  Future<void> save({required String employeeId, required String action}) async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    final records = preferences.getStringList(_key) ?? <String>[];
    records.add(jsonEncode({
      'employeeId': employeeId,
      'action': action,
      'timestamp': DateTime.now().toIso8601String(),
    }));
    await preferences.setStringList(_key, records);
  }

  Future<String?> lastAction(String employeeId) async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    final records = preferences.getStringList(_key) ?? const <String>[];
    for (final value in records.reversed) {
      final record = jsonDecode(value) as Map<String, dynamic>;
      if (record['employeeId'] == employeeId) return record['action'] as String;
    }
    return null;
  }
}
