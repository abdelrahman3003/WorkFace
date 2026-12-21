part of 'attendance_report_cubit.dart';

sealed class AttendanceReportState extends Equatable {
  const AttendanceReportState();
}

final class AttendanceReportInitial extends AttendanceReportState {
  const AttendanceReportInitial({
    required this.fromDate,
    required this.toDate,
  });

  final DateTime fromDate;
  final DateTime toDate;

  @override
  List<Object?> get props => [fromDate, toDate];
}

final class AttendanceReportEmpty extends AttendanceReportState {
  const AttendanceReportEmpty({
    required this.fromDate,
    required this.toDate,
  });

  final DateTime fromDate;
  final DateTime toDate;

  @override
  List<Object?> get props => [fromDate, toDate];
}

final class AttendanceReportReady extends AttendanceReportState {
  const AttendanceReportReady({
    required this.selectedEmployee,
    required this.fromDate,
    required this.toDate,
  });

  final Employee selectedEmployee;
  final DateTime fromDate;
  final DateTime toDate;

  @override
  List<Object?> get props => [selectedEmployee, fromDate, toDate];
}

final class AttendanceReportLoading extends AttendanceReportState {
  const AttendanceReportLoading({
    required this.selectedEmployee,
    required this.fromDate,
    required this.toDate,
  });

  final Employee selectedEmployee;
  final DateTime fromDate;
  final DateTime toDate;

  @override
  List<Object?> get props => [selectedEmployee, fromDate, toDate];
}

final class AttendanceReportLoaded extends AttendanceReportState {
  const AttendanceReportLoaded({
    required this.selectedEmployee,
    required this.fromDate,
    required this.toDate,
    required this.report,
  });

  final Employee selectedEmployee;
  final DateTime fromDate;
  final DateTime toDate;
  final AttendanceReport report;

  @override
  List<Object?> get props => [selectedEmployee, fromDate, toDate, report];
}

final class AttendanceReportError extends AttendanceReportState {
  const AttendanceReportError({
    required this.selectedEmployee,
    required this.fromDate,
    required this.toDate,
    required this.errorMessage,
  });

  final Employee selectedEmployee;
  final DateTime fromDate;
  final DateTime toDate;
  final String errorMessage;

  @override
  List<Object?> get props => [selectedEmployee, fromDate, toDate, errorMessage];
}
