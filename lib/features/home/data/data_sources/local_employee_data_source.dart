import 'package:shared_preferences/shared_preferences.dart';

class LocalEmployeeDataSource {
  LocalEmployeeDataSource({SharedPreferences? preferences})
      : _preferences = preferences;

  static const _key = 'employee_ids';
  final SharedPreferences? _preferences;

  Future<void> saveIds(Iterable<String> ids) async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    await preferences.setStringList(_key, ids.toSet().toList());
  }

  Future<bool> contains(String employeeId) async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    return (preferences.getStringList(_key) ?? const <String>[])
        .contains(employeeId.trim());
  }
}
