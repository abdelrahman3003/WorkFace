class Employee {
  const Employee({
    required this.id,
    this.uid,
    this.code,
    this.name,
  });

  final String id;
  final String? uid;
  final String? code;
  final String? name;

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: '${json['id']}',
        uid: json['uid']?.toString(),
        code: json['code']?.toString(),
        name: json['name']?.toString() ?? json['fullName']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        if (uid != null) 'uid': uid,
        if (code != null) 'code': code,
        if (name != null) 'name': name,
      };
}
