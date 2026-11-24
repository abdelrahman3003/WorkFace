import 'dart:math';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/attendance_log_model.dart';
import '../models/employee_model.dart';

class PunchRecordResult {
  final String? type; // 'check_in' | 'check_out'
  final bool isSuppressed;
  final int cooldownRemainingSeconds;
  final bool isFirstToday;
  final DateTime timestamp;

  const PunchRecordResult({
    this.type,
    this.isSuppressed = false,
    this.cooldownRemainingSeconds = 0,
    this.isFirstToday = false,
    required this.timestamp,
  });

  bool get isCheckIn => type == 'check_in';
  bool get isCheckOut => type == 'check_out';
}

class DatabaseService {
  static final DatabaseService instance = DatabaseService._();
  DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'attendance.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''CREATE TABLE employees(
          code TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          embedding TEXT NOT NULL
        )''');
        await db.execute('''CREATE TABLE logs(
          id TEXT PRIMARY KEY,
          employee_code TEXT NOT NULL,
          type TEXT NOT NULL,
          timestamp TEXT NOT NULL,
          confidence REAL,
          synced INTEGER DEFAULT 0
        )''');
      },
    );
  }

  // ---------- Employees ----------
  Future<void> saveEmployee(Employee employee) async {
    final db = await database;
    await db.insert(
      'employees',
      employee.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Employee>> allEmployees() async {
    final db = await database;
    final rows = await db.query('employees');
    return rows.map((r) => Employee.fromMap(r)).toList();
  }

  Future<Employee?> getEmployee(String code) async {
    final db = await database;
    final rows = await db.query(
      'employees',
      where: 'code = ?',
      whereArgs: [code],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Employee.fromMap(rows.first);
  }

  // ---------- Attendance Punch Logs ----------
  /// Detailed punch returning structured punch result (check_in vs check_out)
  /// First punch of the day records 'check_in', subsequent punch records 'check_out',
  /// alternating thereafter.
  Future<PunchRecordResult> punchDetailed(
    String code,
    double confidence, {
    Duration cooldown = const Duration(seconds: 5),
  }) async {
    final db = await database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();

    final todayLogs = await db.query(
      'logs',
      where: 'employee_code = ? AND timestamp >= ?',
      whereArgs: [code, startOfDay],
      orderBy: 'timestamp DESC',
    );

    if (todayLogs.isNotEmpty) {
      final lastPunchTime = DateTime.parse(todayLogs.first['timestamp'] as String);
      final diff = now.difference(lastPunchTime);
      if (diff < cooldown) {
        final remaining = (cooldown - diff).inSeconds + 1;
        return PunchRecordResult(
          type: null,
          isSuppressed: true,
          cooldownRemainingSeconds: remaining,
          isFirstToday: false,
          timestamp: now,
        );
      }
    }

    // Toggle check_in / check_out alternating based on last punch today:
    // If no punches today -> check_in (Attendance).
    // If last punch today was check_in -> check_out (Check out).
    // If last punch today was check_out -> check_in (Attendance).
    final bool isFirstToday = todayLogs.isEmpty;
    final String type;
    if (isFirstToday) {
      type = 'check_in';
    } else {
      final lastType = todayLogs.first['type'] as String;
      type = (lastType == 'check_in') ? 'check_out' : 'check_in';
    }

    final log = AttendanceLog(
      id: _generateUuid(),
      employeeCode: code,
      type: type,
      timestamp: now,
      confidence: confidence,
      synced: false,
    );

    await db.insert('logs', log.toMap());
    return PunchRecordResult(
      type: type,
      isSuppressed: false,
      cooldownRemainingSeconds: 0,
      isFirstToday: isFirstToday,
      timestamp: now,
    );
  }

  /// Records punch. Returns 'check_in', 'check_out', or null if suppressed by cooldown.
  Future<String?> punch(
    String code,
    double confidence, {
    Duration cooldown = const Duration(seconds: 5),
  }) async {
    final result = await punchDetailed(code, confidence, cooldown: cooldown);
    return result.type;
  }

  /// Get the latest attendance log for an employee today
  Future<AttendanceLog?> getLastPunchToday(String code) async {
    final db = await database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();

    final rows = await db.query(
      'logs',
      where: 'employee_code = ? AND timestamp >= ?',
      whereArgs: [code, startOfDay],
      orderBy: 'timestamp DESC',
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return AttendanceLog.fromMap(rows.first);
  }

  Future<List<AttendanceLog>> unsyncedLogs() async {
    final db = await database;
    final rows = await db.query(
      'logs',
      where: 'synced = 0',
      orderBy: 'timestamp ASC',
    );
    return rows.map((r) => AttendanceLog.fromMap(r)).toList();
  }

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await database;

    // Split into chunks of 400 to avoid SQLite variable limits (max 999)
    const chunkSize = 400;
    for (var i = 0; i < ids.length; i += chunkSize) {
      final batch = ids.sublist(i, min(i + chunkSize, ids.length));
      final placeholders = List.filled(batch.length, '?').join(',');
      await db.rawUpdate(
        'UPDATE logs SET synced = 1 WHERE id IN ($placeholders)',
        batch,
      );
    }
  }

  String _generateUuid() {
    final r = Random.secure();
    String h(int n) =>
        List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${h(8)}-${h(4)}-4${h(3)}-${h(4)}-${h(12)}';
  }
}
