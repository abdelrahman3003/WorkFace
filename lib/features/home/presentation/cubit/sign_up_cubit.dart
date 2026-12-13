import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_strings.dart';
import '../../data/data_sources/local_face_data_source.dart';
import '../../models/employee_face.dart';
import '../../data/data_sources/employee_cache.dart';

enum SignUpStatus { idle, validating, capturing, saving, success, failure }

class SignUpState {
  const SignUpState({this.status = SignUpStatus.idle, this.message});
  final SignUpStatus status;
  final String? message;
}

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit({LocalFaceDataSource? faces})
      : _faces = faces ?? LocalFaceDataSource(),
        super(const SignUpState());

  final LocalFaceDataSource _faces;

  Future<bool> validateEmployee(String employeeId) async {
    emit(const SignUpState(status: SignUpStatus.validating));
    if (!EmployeeCache.instance.contains(employeeId)) {
      await EmployeeCache.instance.loadLocal();
    }
    if (!EmployeeCache.instance.contains(employeeId)) {
      emit(const SignUpState(status: SignUpStatus.failure, message: AppStrings.employeeNotFound));
      return false;
    }
    emit(const SignUpState(status: SignUpStatus.capturing));
    return true;
  }

  Future<void> saveFace({required String employeeId, required List<double> faceId}) async {
    emit(const SignUpState(status: SignUpStatus.saving));
    try {
      await _faces.save(EmployeeFace(employeeId: employeeId, faceId: faceId));
      emit(const SignUpState(status: SignUpStatus.success));
    } catch (error) {
      emit(SignUpState(status: SignUpStatus.failure, message: error.toString()));
    }
  }
}
