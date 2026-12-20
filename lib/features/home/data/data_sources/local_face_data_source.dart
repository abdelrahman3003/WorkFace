import 'dart:convert';

import 'package:kiosk_attendance/features/home/models/employee_face.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalFaceDataSource {
  LocalFaceDataSource({SharedPreferences? preferences})
      : _preferences = preferences;

  static const _key = 'employee_faces';
  final SharedPreferences? _preferences;

  Future<void> save(EmployeeFace face) async {
    final faces = await readAll();
    final updated = [
      ...faces.where((item) => item.employeeId != face.employeeId),
      face,
    ];
    await replaceAll(updated);
  }

  Future<void> deleteByEmployeeId(String employeeId) async {
    final faces = await readAll();
    final remaining =
        faces.where((item) => item.employeeId != employeeId).toList();
    await replaceAll(remaining);
  }

  Future<void> replaceAll(List<EmployeeFace> faces) async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    await preferences.setStringList(
      _key,
      faces
          .map((item) => jsonEncode({
                'employeeId': item.employeeId,
                'faceId': item.faceId,
                if (item.employeeUid != null) 'employeeUid': item.employeeUid,
                if (item.fingerprintUid != null)
                  'fingerprintUid': item.fingerprintUid,
              }))
          .toList(),
    );
  }

  Future<List<EmployeeFace>> readAll() async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    final values = preferences.getStringList(_key) ?? const <String>[];
    return values.map((value) {
      final json = jsonDecode(value) as Map<String, dynamic>;
      return EmployeeFace(
        employeeId: json['employeeId'] as String,
        employeeUid: json['employeeUid'] as String?,
        fingerprintUid: json['fingerprintUid'] as String?,
        faceId: (json['faceId'] as List)
            .map((item) => (item as num).toDouble())
            .toList(),
      );
    }).toList();
  }
}
