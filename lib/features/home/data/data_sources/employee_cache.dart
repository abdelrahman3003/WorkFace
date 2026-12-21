import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/employee.dart';

class EmployeeCache {
  EmployeeCache._();
  static final instance = EmployeeCache._();

  static const _key = 'employee_ids';
  static const _recordsKey = 'employee_records';
  List<Employee> employees = const [];

  Future<void> loadLocal() async {
    final preferences = await SharedPreferences.getInstance();
    final records = preferences.getStringList(_recordsKey);
    if (records != null && records.isNotEmpty) {
      employees = records
          .map((item) =>
              Employee.fromJson(jsonDecode(item) as Map<String, dynamic>))
          .toList();
      return;
    }
    final ids = preferences.getStringList(_key) ?? const <String>[];
    employees = ids.map((id) => Employee(id: id)).toList();
  }

  Future<void> replace(List<Employee> value) async {
    employees = List.unmodifiable(value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _recordsKey,
      employees.map((employee) => jsonEncode(employee.toJson())).toList(),
    );
    await preferences.setStringList(
      _key,
      employees
          .expand((employee) =>
              [employee.id, if (employee.code != null) employee.code!])
          .toSet()
          .toList(),
    );
  }

  Employee? findByIdOrCode(String employeeId) {
    final query = employeeId.trim();
    for (final employee in employees) {
      if (employee.id == query || employee.code == query) {
        return employee;
      }
    }
    return null;
  }

  bool contains(String employeeId) => findByIdOrCode(employeeId) != null;
}
