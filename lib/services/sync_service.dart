import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'database_service.dart';

class SyncService {
  // Configurable settings
  String apiUrl;
  String apiKey;
  String deviceId;
  Duration syncInterval;

  SyncService({
    this.apiUrl = 'https://your-api.com/api/attendance/sync',
    this.apiKey = 'CHANGE_ME',
    this.deviceId = 'kiosk-01',
    this.syncInterval = const Duration(minutes: 15),
  });

  Timer? _timer;
  bool _isSyncing = false;

  void start() {
    syncNow();
    _timer?.cancel();
    _timer = Timer.periodic(syncInterval, (_) => syncNow());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<bool> syncNow() async {
    if (_isSyncing) return false;
    _isSyncing = true;

    try {
      final pendingLogs = await DatabaseService.instance.unsyncedLogs();
      if (pendingLogs.isEmpty) {
        return true;
      }

      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final response = await http
          .post(
            Uri.parse(apiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'device_id': deviceId,
              'date': dateStr,
              'records': pendingLogs.map((l) => l.toApiJson()).toList(),
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final ids = pendingLogs.map((l) => l.id).toList();
        await DatabaseService.instance.markSynced(ids);
        debugPrint('SyncService: Successfully synced ${ids.length} records.');
        return true;
      } else {
        debugPrint(
            'SyncService: Server returned HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      debugPrint('SyncService error: $e');
    } finally {
      _isSyncing = false;
    }
    return false;
  }
}
