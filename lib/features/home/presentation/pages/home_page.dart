import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/service_locator.dart';
import '../cubit/home/home_cubit.dart';
import '../widgets/home_action_card.dart';
import 'attendance_page.dart';
import 'sign_up_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.cameras});
  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<HomeCubit>()..initialize(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F8FA),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: HomeActionCard(
                title: AppStrings.attendanceKiosk,
                subtitle: AppStrings.attendanceDescription,
                actions: [
                  HomePrimaryButton(
                    icon: Icons.login_rounded,
                    label: AppStrings.checkInTitle,
                    backgroundColor: const Color(0xFF0D9488),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AttendancePage(
                          cameras: cameras,
                          isCheckOut: false,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  HomePrimaryButton(
                    icon: Icons.logout_rounded,
                    label: AppStrings.checkOutTitle,
                    backgroundColor: const Color(0xFFD97706),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AttendancePage(
                          cameras: cameras,
                          isCheckOut: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SignUpPage(cameras: cameras),
                      ),
                    ),
                    icon: const Icon(Icons.people_outline_rounded),
                    label: Text(AppStrings.employeesList),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0D9488),
                      side: const BorderSide(color: Color(0xFF0D9488)),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
