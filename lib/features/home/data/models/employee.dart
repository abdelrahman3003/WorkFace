class Employee {
  const Employee({required this.id, this.code});

  final String id;
  final String? code;

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: '${json['id']}',
        code: json['code']?.toString(),
      );
}
