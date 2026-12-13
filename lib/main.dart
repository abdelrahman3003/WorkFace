import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/services/dio_client.dart';
import 'features/auth/data/data_sources/token_storage.dart';
import 'features/auth/data/data_sources/auth_api_data_source.dart';
import 'features/auth/data/repositories/auth_repository.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/pages/sign_in_page.dart';
import 'features/home/presentation/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cameras = await availableCameras();
  final dio = DioClient().dio;
  final repository = AuthRepository(
    api: AuthApiDataSource(dio: dio, tokenStorage: TokenStorage()),
  );
  final authCubit = AuthCubit(repository);
  await authCubit.restoreSession();
  runApp(App(authCubit: authCubit, cameras: cameras));
}

class App extends StatelessWidget {
  const App({super.key, required this.authCubit, required this.cameras});

  final AuthCubit authCubit;
  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
        home: BlocProvider.value(
          value: authCubit,
          child: authCubit.state.isAuthenticated
              ? _AuthenticatedHome(cameras: cameras)
              : SignInPage(cameras: cameras),
        ),
      );
}

class _AuthenticatedHome extends StatelessWidget {
  const _AuthenticatedHome({required this.cameras});
  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) => HomePage(cameras: cameras);
}
