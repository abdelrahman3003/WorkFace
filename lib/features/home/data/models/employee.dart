class Employee {
  const Employee({
    required this.id,
    this.uid,
    this.code,
    this.name,
    this.localName,
    this.foreignName,
    this.positionLocalName,
    this.positionForeignName,
  });

  final String id;
  final String? uid;
  final String? code;
  final String? name;
  final String? localName;
  final String? foreignName;
  final String? positionLocalName;
  final String? positionForeignName;

  String? localizedName(String languageCode) {
    if (languageCode == 'en') {
      return _firstNonEmpty([foreignName, localName, name]);
    }
    return _firstNonEmpty([localName, foreignName, name]);
  }

  String? localizedPosition(String languageCode) {
    if (languageCode == 'en') {
      return _firstNonEmpty([positionForeignName, positionLocalName]);
    }
    return _firstNonEmpty([positionLocalName, positionForeignName]);
  }

  static String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: '${json['id']}',
        uid: json['uid']?.toString(),
        code: json['code']?.toString(),
        localName: json['localName']?.toString(),
        foreignName: json['foreignName']?.toString(),
        positionLocalName: json['positionLocalName']?.toString(),
        positionForeignName: json['positionForeignName']?.toString(),
        name: _extractName(json),
      );

  static String? _extractName(Map<String, dynamic> json) {
    final normalized = <String, dynamic>{};
    for (final entry in json.entries) {
      normalized[entry.key.toLowerCase()] = entry.value;
    }

    for (final key in const [
      'localname',
      'foreignname',
      'name',
      'fullname',
      'employeename',
      'empname',
      'displayname',
      'namear',
      'fullnamear',
      'arabicname',
      'nameen',
      'fullnameen',
      'englishname',
    ]) {
      final value = normalized[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is Map) {
        final nested = (value['ar'] ?? value['en'] ?? value.values.firstOrNull)
            ?.toString()
            .trim();
        if (nested != null && nested.isNotEmpty) return nested;
      }
    }

    final parts = [
      normalized['firstname'] ??
          normalized['firstnamear'] ??
          normalized['firstnameen'],
      normalized['middlename'] ?? normalized['secondname'],
      normalized['lastname'] ??
          normalized['lastnamear'] ??
          normalized['lastnameen'],
    ]
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return parts.isEmpty ? null : parts.join(' ');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (uid != null) 'uid': uid,
        if (code != null) 'code': code,
        if (name != null) 'name': name,
        if (localName != null) 'localName': localName,
        if (foreignName != null) 'foreignName': foreignName,
        if (positionLocalName != null) 'positionLocalName': positionLocalName,
        if (positionForeignName != null)
          'positionForeignName': positionForeignName,
      };
}
