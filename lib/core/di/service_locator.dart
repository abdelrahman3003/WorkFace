import 'package:camera/camera.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/data/data_sources/auth_api_data_source.dart';
import '../../features/auth/data/data_sources/token_storage.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/home/data/data_sources/employee_api_data_source.dart';
import '../../features/home/data/data_sources/local_attendance_data_source.dart';
import '../../features/home/data/data_sources/local_face_data_source.dart';
import '../../features/home/data/models/employee.dart';
import '../../features/home/data/repositories/attendance_repository.dart';
import '../../features/home/data/repositories/employee_repository.dart';
import '../../features/home/presentation/cubit/attendance/attendance_cubit.dart';
import '../../features/home/presentation/cubit/attendance_report/attendance_report_cubit.dart';
import '../../features/home/presentation/cubit/home/home_cubit.dart';
import '../../features/home/presentation/cubit/sign_up/sign_up_cubit.dart';
import '../networking/dio_client.dart';
import '../services/attendance_service.dart';
import '../services/camera_service.dart';
import '../services/face_id_service.dart';

final GetIt sl = GetIt.instance;

void setupServiceLocator() {
  if (sl.isRegistered<Dio>()) return;

  // Core
  sl.registerLazySingleton<Dio>(() => DioClient().dio);
  sl.registerLazySingleton<TokenStorage>(() => TokenStorage());
  sl.registerFactory<CameraService>(() => CameraService());
  sl.registerFactory<FaceIdService>(() => FaceIdService());
  sl.registerFactory<AttendanceService>(
    () => AttendanceService(
      cameraService: sl<CameraService>(),
      faceIdService: sl<FaceIdService>(),
      employeeRepository: sl<EmployeeRepository>(),
      attendanceRepository: sl<AttendanceRepository>(),
    ),
  );

  // DataSources
  sl.registerLazySingleton<AuthApiDataSource>(
    () => AuthApiDataSource(dio: sl<Dio>(), tokenStorage: sl<TokenStorage>()),
  );
  sl.registerLazySingleton<EmployeeApiDataSource>(
    () => EmployeeApiDataSource(
      dio: sl<Dio>(),
      tokenStorage: sl<TokenStorage>(),
    ),
  );
  sl.registerLazySingleton<LocalAttendanceDataSource>(
    () => LocalAttendanceDataSource(),
  );
  sl.registerLazySingleton<LocalFaceDataSource>(
    () => LocalFaceDataSource(),
  );

  // Repositories
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepository(api: sl<AuthApiDataSource>()),
  );
  sl.registerLazySingleton<AttendanceRepository>(
    () => AttendanceRepository(
      api: sl<EmployeeApiDataSource>(),
      local: sl<LocalAttendanceDataSource>(),
    ),
  );
  sl.registerLazySingleton<EmployeeRepository>(
    () => EmployeeRepository(
      api: sl<EmployeeApiDataSource>(),
      faces: sl<LocalFaceDataSource>(),
    ),
  );

  // Cubits
  sl.registerFactory<AuthCubit>(() => AuthCubit(sl<AuthRepository>()));
  sl.registerFactory<HomeCubit>(
    () => HomeCubit(
      employeeRepository: sl<EmployeeRepository>(),
      attendanceRepository: sl<AttendanceRepository>(),
    ),
  );
  sl.registerFactory<SignUpCubit>(
    () => SignUpCubit(repository: sl<EmployeeRepository>()),
  );
  sl.registerFactoryParam<AttendanceReportCubit, Employee?, void>(
    (initialEmployee, _) => AttendanceReportCubit(
      initialEmployee: initialEmployee,
      attendanceRepository: sl<AttendanceRepository>(),
      employeeRepository: sl<EmployeeRepository>(),
    ),
  );
  sl.registerFactoryParam<AttendanceCubit, List<CameraDescription>, bool>(
    (cameras, isCheckOut) => AttendanceCubit(
      cameras: cameras,
      isCheckOut: isCheckOut,
      attendanceService: sl<AttendanceService>(),
    ),
  );
}
