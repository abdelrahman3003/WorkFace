import 'dart:convert';

class Employee {
  final String code;
  final String name;
  final List<double> embedding;

  const Employee({
    required this.code,
    required this.name,
    required this.embedding,
  });

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'embedding': jsonEncode(embedding),
    };
  }

  factory Employee.fromMap(Map<String, dynamic> map) {
    return Employee(
      code: map['code'] as String,
      name: map['name'] as String,
      embedding: (jsonDecode(map['embedding'] as String) as List)
          .map((v) => (v as num).toDouble())
          .toList(),
    );
  }
}
