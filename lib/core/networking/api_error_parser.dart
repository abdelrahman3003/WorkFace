import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/app_strings.dart';

String parseApiError(Object error, {required String fallback}) {
  if (error is FormatException) return error.message;
  if (error is StateError) return error.message;

  if (error is DioException) {
    final fromResponse = _extractFromData(error.response?.data);
    if (fromResponse != null && fromResponse.isNotEmpty) {
      return fromResponse;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return AppStrings.connectionError;
      default:
        break;
    }

    final statusMsg = error.response?.statusMessage;
    if (statusMsg != null && statusMsg.trim().isNotEmpty) {
      return statusMsg.trim();
    }
    return error.message ?? fallback;
  }

  return error.toString();
}

String? _extractFromData(Object? data) {
  if (data == null) return null;

  if (data is String) {
    final trimmed = data.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      final nested = _extractFromData(decoded);
      if (nested != null && nested.isNotEmpty) return nested;
    } catch (_) {
      // Plain text error body from backend
    }
    return trimmed;
  }

  if (data is List) {
    final parts = data
        .map((e) => _extractFromData(e) ?? e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.isEmpty ? null : parts.join('\n');
  }

  if (data is Map) {
    final normalized = <String, dynamic>{};
    for (final entry in data.entries) {
      normalized[entry.key.toString().toLowerCase()] = entry.value;
    }

    for (final key in const [
      'title',
      'message',
      'errormessage',
      'error_description',
      'detail',
      'error',
      'msg',
      'reason',
    ]) {
      final value = normalized[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is Map || value is List) {
        final nested = _extractFromData(value);
        if (nested != null && nested.isNotEmpty) return nested;
      }
    }

    for (final key in const ['errors', 'messages']) {
      final value = normalized[key];
      if (value is List) {
        final nested = _extractFromData(value);
        if (nested != null && nested.isNotEmpty) return nested;
      } else if (value is Map) {
        final parts = <String>[];
        for (final entry in value.values) {
          final item = _extractFromData(entry);
          if (item != null && item.isNotEmpty) parts.add(item);
        }
        if (parts.isNotEmpty) return parts.join('\n');
      }
    }
  }

  return null;
}
