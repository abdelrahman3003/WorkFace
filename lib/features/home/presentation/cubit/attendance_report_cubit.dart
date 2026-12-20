import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/services/dio_client.dart';
import '../../../../core/utils/api_error_parser.dart';
import '../../../auth/data/data_sources/token_storage.dart';
import '../../data/data_sources/employee_api_data_source.dart';
import '../../data/data_sources/employee_cache.dart';
import '../../data/models/attendance_report.dart';
import '../../data/models/employee.dart';
import '../../data/repositories/attendance_repository.dart';

enum AttendanceReportStatus { idle, loading, loaded, error }

class AttendanceReportState {
  const AttendanceReportState({
    this.status = AttendanceReportStatus.idle,
    this.employees = const [],
    this.selectedEmployee,
    required this.fromDate,
    required this.toDate,
    this.report,
    this.errorMessage,
  });

  final AttendanceReportStatus status;
  final List<Employee> employees;
  final Employee? selectedEmployee;
  final DateTime fromDate;
  final DateTime toDate;
  final AttendanceReport? report;
  final String? errorMessage;

  AttendanceReportState copyWith({
    AttendanceReportStatus? status,
    List<Employee>? employees,
    Employee? selectedEmployee,
    DateTime? fromDate,
    DateTime? toDate,
    AttendanceReport? report,
    String? errorMessage,
  }) =>
      AttendanceReportState(
        status: status ?? this.status,
        employees: employees ?? this.employees,
        selectedEmployee: selectedEmployee ?? this.selectedEmployee,
        fromDate: fromDate ?? this.fromDate,
        toDate: toDate ?? this.toDate,
        report: report ?? this.report,
        errorMessage: errorMessage,
      );
}

class AttendanceReportCubit extends Cubit<AttendanceReportState> {
  AttendanceReportCubit({
    Employee? initialEmployee,
    AttendanceRepository? repository,
  })  : _repository = repository ??
            AttendanceRepository(
              api: EmployeeApiDataSource(
                dio: DioClient().dio,
                tokenStorage: TokenStorage(),
              ),
            ),
        super(_initialState(initialEmployee));

  final AttendanceRepository _repository;

  static AttendanceReportState _initialState(Employee? initialEmployee) {
    final now = DateTime.now();
    return AttendanceReportState(
      selectedEmployee: initialEmployee,
      fromDate: DateTime(now.year, now.month, 1),
      toDate: DateTime(now.year, now.month, now.day),
    );
  }

  Future<void> initialize() async {
    if (EmployeeCache.instance.employees.isEmpty) {
      await EmployeeCache.instance.loadLocal();
    }
    final list = EmployeeCache.instance.employees;
    final selected = state.selectedEmployee ?? (list.isNotEmpty ? list.first : null);
    emit(state.copyWith(employees: list, selectedEmployee: selected));
    if (selected != null) {
      await loadReport();
    }
  }

  void selectEmployee(Employee? employee) {
    emit(state.copyWith(selectedEmployee: employee));
  }

  void setFromDate(DateTime date) {
    emit(state.copyWith(fromDate: DateTime(date.year, date.month, date.day)));
  }

  void setToDate(DateTime date) {
    emit(state.copyWith(toDate: DateTime(date.year, date.month, date.day)));
  }

  Future<void> loadReport() async {
    final emp = state.selectedEmployee;
    final employeeId = int.tryParse(emp?.id ?? '');
    if (employeeId == null) {
      emit(state.copyWith(
        status: AttendanceReportStatus.error,
        errorMessage: AppStrings.invalidEmployeeId,
      ));
      return;
    }

    if (state.toDate.isBefore(state.fromDate)) {
      emit(state.copyWith(
        status: AttendanceReportStatus.error,
        errorMessage: AppStrings.invalidDateRange,
      ));
      return;
    }

    if (state.toDate.difference(state.fromDate).inDays > 92) {
      emit(state.copyWith(
        status: AttendanceReportStatus.error,
        errorMessage: AppStrings.maxRange93Days,
      ));
      return;
    }

    emit(state.copyWith(status: AttendanceReportStatus.loading));
    try {
      final report = await _repository.getAttendanceReport(
        employeeId: employeeId,
        fromDate: state.fromDate,
        toDate: state.toDate,
      );
      emit(state.copyWith(
        status: AttendanceReportStatus.loaded,
        report: report,
      ));
    } catch (error) {
      emit(state.copyWith(
        status: AttendanceReportStatus.error,
        errorMessage: parseApiError(error, fallback: AppStrings.failed),
      ));
    }
  }
}
