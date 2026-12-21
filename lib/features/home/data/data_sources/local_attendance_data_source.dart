import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pending_punch.dart';

class LocalAttendanceDataSource {
  LocalAttendanceDataSource({SharedPreferences? preferences})
      : _preferences = preferences;

  static const _key = 'local_attendance_records';
  static const _pendingKey = 'pending_offline_punches';
  final SharedPreferences? _preferences;

  Future<void> save(
      {required String employeeId, required String action}) async {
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

  Future<void> enqueuePendingPunch(PendingPunch punch) async {
    final current = await getPendingPunches();
    if (current.any((item) => item.id == punch.id)) return;
    final updated = [...current, punch]
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    await _savePendingList(updated);
  }

  Future<List<PendingPunch>> getPendingPunches() async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    final raw = preferences.getStringList(_pendingKey) ?? const <String>[];
    final items = raw
        .map(
            (e) => PendingPunch.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return items;
  }

  Future<void> markPendingPunchProcessed(String id) async {
    final current = await getPendingPunches();
    final remaining = current.where((item) => item.id != id).toList();
    await _savePendingList(remaining);
  }

  Future<void> _savePendingList(List<PendingPunch> list) async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    await preferences.setStringList(
      _pendingKey,
      list.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}
