import 'dart:convert';
import 'dart:math';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Employee {
  final String code;
  final String name;
  final List<double> embedding;
  Employee(this.code, this.name, this.embedding);
}

class AttendanceDb {
  static final AttendanceDb instance = AttendanceDb._();
  AttendanceDb._();
  late Database _db;

  Future<void> init() async {
    _db = await openDatabase(
      join(await getDatabasesPath(), 'attendance.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''CREATE TABLE employees(
          code TEXT PRIMARY KEY, name TEXT NOT NULL, embedding TEXT NOT NULL)''');
        await db.execute('''CREATE TABLE logs(
          id TEXT PRIMARY KEY, employee_code TEXT NOT NULL, type TEXT NOT NULL,
          timestamp TEXT NOT NULL, confidence REAL, synced INTEGER DEFAULT 0)''');
      },
    );
  }

  // ---------- الموظفين ----------
  Future<void> saveEmployee(Employee e) => _db.insert(
        'employees',
        {'code': e.code, 'name': e.name, 'embedding': jsonEncode(e.embedding)},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<List<Employee>> allEmployees() async {
    final rows = await _db.query('employees');
    return rows
        .map((r) => Employee(
              r['code'] as String,
              r['name'] as String,
              (jsonDecode(r['embedding'] as String) as List)
                  .map((v) => (v as num).toDouble())
                  .toList(),
            ))
        .toList();
  }

  // ---------- البصمات ----------
  /// يرجع "check_in" أو "check_out"، أو null لو البصمة مكررة (خلال فاصل المنع).
  Future<String?> punch(String code, double confidence,
      {Duration cooldown = const Duration(minutes: 1)}) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();

    final today = await _db.query('logs',
        where: 'employee_code = ? AND timestamp >= ?',
        whereArgs: [code, startOfDay],
        orderBy: 'timestamp DESC');

    if (today.isNotEmpty) {
      final last = DateTime.parse(today.first['timestamp'] as String);
      if (now.difference(last) < cooldown) return null;
    }

    // أول بصمة في اليوم = حضور، أي بصمة بعدها = انصراف (الباك إند ياخد آخر واحدة)
    final type = today.isEmpty ? 'check_in' : 'check_out';

    await _db.insert('logs', {
      'id': _uuid(),
      'employee_code': code,
      'type': type,
      'timestamp': now.toIso8601String(),
      'confidence': confidence,
      'synced': 0,
    });
    return type;
  }

  Future<List<Map<String, Object?>>> unsynced() =>
      _db.query('logs', where: 'synced = 0', orderBy: 'timestamp ASC');

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final marks = List.filled(ids.length, '?').join(',');
    await _db.rawUpdate('UPDATE logs SET synced = 1 WHERE id IN ($marks)', ids);
  }

  String _uuid() {
    final r = Random.secure();
    String h(int n) =>
        List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${h(8)}-${h(4)}-4${h(3)}-${h(4)}-${h(12)}';
  }
}
