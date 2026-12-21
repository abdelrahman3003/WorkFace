import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/employee_repository.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required EmployeeRepository employeeRepository,
    required AttendanceRepository attendanceRepository,
  })  : _employeeRepository = employeeRepository,
        _attendanceRepository = attendanceRepository,
        super(const HomeInitial());

  final EmployeeRepository _employeeRepository;
  final AttendanceRepository _attendanceRepository;

  Future<void> initialize() async {
    emit(const HomeSyncing());
    await _employeeRepository.loadLocalEmployees();
    _attendanceRepository.startAutoSync();
    await _attendanceRepository.syncPendingPunches();
    await _employeeRepository.syncEmployeesAndFaces();
    if (!isClosed) {
      emit(const HomeReady());
    }
  }

  @override
  Future<void> close() {
    _attendanceRepository.stopAutoSync();
    return super.close();
  }
}
