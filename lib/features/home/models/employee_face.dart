class EmployeeFace {
  const EmployeeFace({
    required this.employeeId,
    required this.faceId,
    this.employeeUid,
    this.fingerprintUid,
  });

  final String employeeId;
  final List<double> faceId;
  final String? employeeUid;
  final String? fingerprintUid;
}
