import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'attendance_db.dart';

class SyncService {
  // ======= عدّل الإعدادات دي =======
  static const String apiUrl = 'https://your-api.com/api/attendance/sync';
  static const String apiKey = 'CHANGE_ME';
  static const String deviceId = 'kiosk-01';
  static const int syncHour = 23; // 11 مساءً
  // =================================

  Timer? _timer;
  DateTime? _lastAttempt;

  /// بتتشيك كل 10 دقايق: لو الساعة >= وقت المزامنة وفي بصمات معلقة، تبعت.
  /// لو فشلت (مفيش نت) بتعيد المحاولة كل ساعة. وكمان بتحاول عند فتح التطبيق.
  void start() {
    syncIfNeeded(force: true);
    _timer = Timer.periodic(const Duration(minutes: 10), (_) => syncIfNeeded());
  }

  void stop() => _timer?.cancel();

  Future<void> syncIfNeeded({bool force = false}) async {
    final now = DateTime.now();
    if (!force && now.hour < syncHour) return;
    if (_lastAttempt != null &&
        now.difference(_lastAttempt!) < const Duration(hours: 1) &&
        !force) {
      return;
    }
    _lastAttempt = now;
    await syncNow();
  }

  Future<bool> syncNow() async {
    final pending = await AttendanceDb.instance.unsynced();
    if (pending.isEmpty) return true;

    try {
      final now = DateTime.now();
      final res = await http
          .post(
            Uri.parse(apiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'device_id': deviceId,
              'date':
                  '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
              'records': pending
                  .map((r) => {
                        'id': r['id'],
                        'employee_code': r['employee_code'],
                        'type': r['type'],
                        'timestamp': r['timestamp'],
                        'confidence': r['confidence'],
                      })
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode == 200) {
        await AttendanceDb.instance
            .markSynced(pending.map((r) => r['id'] as String).toList());
        return true;
      }
    } catch (_) {
      // مفيش نت أو السيرفر واقع - هيحاول تاني
    }
    return false;
  }
}
