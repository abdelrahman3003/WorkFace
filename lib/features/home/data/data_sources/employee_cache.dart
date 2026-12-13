import 'package:shared_preferences/shared_preferences.dart';

import '../models/employee.dart';

class EmployeeCache {
  EmployeeCache._();
  static final instance = EmployeeCache._();

  static const _key = 'employee_ids';
  List<Employee> employees = const [];

  Future<void> loadLocal() async {
    final preferences = await SharedPreferences.getInstance();
    final ids = preferences.getStringList(_key) ?? const <String>[];
    employees = ids.map((id) => Employee(id: id)).toList();
  }

  Future<void> replace(List<Employee> value) async {
    employees = List.unmodifiable(value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _key,
      employees.expand((employee) => [employee.id, if (employee.code != null) employee.code!]).toSet().toList(),
    );
  }

  bool contains(String employeeId) => employees.any(
        (employee) => employee.id == employeeId.trim() || employee.code == employeeId.trim(),
      );
}
