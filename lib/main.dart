import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/constants/app_strings.dart';
import 'core/di/service_locator.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/pages/sign_in_page.dart';
import 'features/home/presentation/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  setupServiceLocator();

  final cameras = await availableCameras();
  final authCubit = sl<AuthCubit>();
  await authCubit.restoreSession();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('ar'),
      startLocale: const Locale('ar'),
      child: App(authCubit: authCubit, cameras: cameras),
    ),
  );
}

class App extends StatelessWidget {
  const App({super.key, required this.authCubit, required this.cameras});

  final AuthCubit authCubit;
  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppStrings.appName,
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
        home: BlocProvider.value(
          value: authCubit,
          child: authCubit.state.isAuthenticated
              ? HomePage(cameras: cameras)
              : SignInPage(cameras: cameras),
        ),
      );
}
