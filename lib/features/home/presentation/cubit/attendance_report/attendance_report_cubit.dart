import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_strings.dart';
import '../../../data/models/attendance_report.dart';
import '../../../data/models/employee.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/employee_repository.dart';

part 'attendance_report_state.dart';

class AttendanceReportCubit extends Cubit<AttendanceReportState> {
  AttendanceReportCubit({
    Employee? initialEmployee,
    required AttendanceRepository attendanceRepository,
    required EmployeeRepository employeeRepository,
  })  : _attendanceRepository = attendanceRepository,
        _employeeRepository = employeeRepository,
        _selectedEmployee = initialEmployee,
        _fromDate = _defaultFromDate(),
        _toDate = _defaultToDate(),
        super(AttendanceReportInitial(
          fromDate: _defaultFromDate(),
          toDate: _defaultToDate(),
        ));

  final AttendanceRepository _attendanceRepository;
  final EmployeeRepository _employeeRepository;

  Employee? _selectedEmployee;
  DateTime _fromDate;
  DateTime _toDate;

  static DateTime _defaultFromDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  static DateTime _defaultToDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> initialize() async {
    if (_selectedEmployee == null) {
      final list = await _employeeRepository.getEmployees(syncRemote: false);
      if (list.isNotEmpty) {
        _selectedEmployee = list.first;
      }
    }

    if (_selectedEmployee == null) {
      emit(AttendanceReportEmpty(fromDate: _fromDate, toDate: _toDate));
      return;
    }

    await loadReport();
  }

  void setFromDate(DateTime date) {
    _fromDate = DateTime(date.year, date.month, date.day);
    _emitUpdatedDateRange();
  }

  void setToDate(DateTime date) {
    _toDate = DateTime(date.year, date.month, date.day);
    _emitUpdatedDateRange();
  }

  void _emitUpdatedDateRange() {
    final employee = _selectedEmployee;
    if (employee == null) {
      emit(AttendanceReportEmpty(fromDate: _fromDate, toDate: _toDate));
      return;
    }
    emit(AttendanceReportReady(
      selectedEmployee: employee,
      fromDate: _fromDate,
      toDate: _toDate,
    ));
  }

  Future<void> loadReport() async {
    final employee = _selectedEmployee;
    if (employee == null) {
      emit(AttendanceReportEmpty(fromDate: _fromDate, toDate: _toDate));
      return;
    }

    emit(AttendanceReportLoading(
      selectedEmployee: employee,
      fromDate: _fromDate,
      toDate: _toDate,
    ));

    final result = await _attendanceRepository.getAttendanceReport(
      employeeIdRaw: employee.id,
      fromDate: _fromDate,
      toDate: _toDate,
    );

    if (result.isSuccess && result.data != null) {
      emit(AttendanceReportLoaded(
        selectedEmployee: employee,
        fromDate: _fromDate,
        toDate: _toDate,
        report: result.data!,
      ));
    } else {
      emit(AttendanceReportError(
        selectedEmployee: employee,
        fromDate: _fromDate,
        toDate: _toDate,
        errorMessage: result.error ?? AppStrings.failed,
      ));
    }
  }
}
