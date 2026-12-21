import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_strings.dart';
import '../../../data/models/employee.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../models/employee_face.dart';

part 'sign_up_state.dart';

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit({required EmployeeRepository repository})
      : _repository = repository,
        super(const SignUpInitial());

  final EmployeeRepository _repository;

  Future<List<Employee>> loadEmployees({bool syncRemote = true}) =>
      _repository.getEmployees(syncRemote: syncRemote);

  Future<List<EmployeeFace>> loadExistingFaces({bool syncRemote = false}) =>
      _repository.getFaces(syncRemote: syncRemote);

  void setCapturing([String? message]) {
    emit(SignUpCapturing(message: message ?? AppStrings.captureFaceId));
  }

  void setFailure(String message) {
    emit(SignUpFailure(message: message));
  }

  Future<Employee?> findEmployee(String employeeId) async {
    emit(const SignUpValidating());
    final result = await _repository.findEmployee(employeeId);
    if (result.isSuccess) {
      emit(const SignUpInitial());
      return result.data;
    }
    emit(SignUpFailure(message: result.error ?? AppStrings.employeeNotFound));
    return null;
  }

  Future<bool> validateEmployee(String employeeId) async {
    emit(const SignUpValidating());
    final result = await _repository.findEmployee(employeeId);
    if (result.isSuccess) {
      emit(SignUpCapturing(message: AppStrings.captureFaceId));
      return true;
    }
    emit(SignUpFailure(message: result.error ?? AppStrings.employeeNotFound));
    return false;
  }

  Future<void> saveFace({
    required String employeeId,
    required List<double> faceId,
  }) async {
    emit(const SignUpSaving());
    final result = await _repository.registerEmployeeFace(
      employeeId: employeeId,
      faceId: faceId,
    );
    if (result.isSuccess) {
      emit(const SignUpSuccess());
    } else {
      emit(SignUpFailure(
        message: result.error ?? AppStrings.registrationFailed,
      ));
    }
  }

  Future<bool> deleteEmployeeFingerprint(String employeeId) async {
    final result = await _repository.deleteEmployeeFingerprint(employeeId);
    if (result.isSuccess) return true;

    emit(SignUpFailure(message: result.error ?? AppStrings.failed));
    return false;
  }
}
