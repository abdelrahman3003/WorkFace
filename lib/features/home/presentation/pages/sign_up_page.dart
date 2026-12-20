import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../data/models/employee.dart';
import '../cubit/sign_up_cubit.dart';
import 'attendance_report_page.dart';
import 'face_registration_page.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key, required this.cameras});
  final List<CameraDescription> cameras;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _employeeId = TextEditingController();
  final SignUpCubit _cubit = SignUpCubit();
  List<Employee> _employees = const [];
  Set<String> _registeredEmployeeIds = const {};
  bool _loadingList = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _employeeId.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() => _loadingList = true);
    }
    final results = await Future.wait([
      _cubit.loadEmployees(syncRemote: true),
      _cubit.loadExistingFaces(syncRemote: true),
    ]);
    if (!mounted) return;
    final employees = results[0] as List<Employee>;
    final faces = results[1] as List;
    setState(() {
      _employees = employees;
      _registeredEmployeeIds =
          faces.map((f) => f.employeeId as String).toSet();
      _loadingList = false;
    });
  }

  Future<void> _openEmployeeDestination(Employee employee, bool hasFace) async {
    if (!hasFace) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FaceRegistrationPage(
            cameras: widget.cameras,
            employee: employee,
          ),
        ),
      );
      await _loadData();
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AttendanceReportPage(initialEmployee: employee),
        ),
      );
    }
  }

  Future<void> _onOkPressed() async {
    final employee = await _cubit.findEmployee(_employeeId.text.trim());
    if (!mounted || employee == null) return;
    final hasFace = _registeredEmployeeIds.contains(employee.id);
    await _openEmployeeDestination(employee, hasFace);
  }

  Future<bool> _confirmAndDeleteFingerprint(Employee employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppStrings.deleteFingerprint),
        content: Text(AppStrings.deleteFingerprintConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: Text(AppStrings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFF0D9488)),
              const SizedBox(height: 16),
              Text(
                AppStrings.deleting,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final bool deleted;
    try {
      deleted = await _cubit.deleteEmployeeFingerprint(employee.id);
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    if (!mounted) return false;
    if (deleted) {
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.fingerprintDeleted),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
        value: _cubit,
        child: BlocListener<SignUpCubit, SignUpState>(
          listener: (context, state) {
            if (state.status == SignUpStatus.failure && state.message != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message!),
                  backgroundColor: const Color(0xFFDC2626),
                ),
              );
            }
          },
          child: BlocBuilder<SignUpCubit, SignUpState>(
            builder: (context, state) {
              final isValidating = state.status == SignUpStatus.validating;
              return Scaffold(
                backgroundColor: const Color(0xFFF6F8FA),
                appBar: AppBar(
                  title: Text(AppStrings.employeesList),
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                ),
                body: SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _employeeId,
                                decoration: InputDecoration(
                                  labelText: AppStrings.employeeId,
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onSubmitted: (_) =>
                                    isValidating ? null : _onOkPressed(),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: isValidating ? null : _onOkPressed,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0D9488),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: isValidating
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(AppStrings.ok),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _loadingList
                            ? const Center(child: CircularProgressIndicator())
                            : _employees.isEmpty
                                ? Center(
                                    child: Text(AppStrings.noEmployeesFound))
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 4, 16, 16),
                                    itemCount: _employees.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, index) {
                                      final employee = _employees[index];
                                      final hasFace = _registeredEmployeeIds
                                          .contains(employee.id);
                                      final langCode =
                                          context.locale.languageCode;
                                      final displayName =
                                          employee.localizedName(langCode);
                                      final position =
                                          employee.localizedPosition(langCode);
                                      final title = displayName ??
                                          '${AppStrings.employeeId}: ${employee.code ?? employee.id}';
                                      final idPart = employee.code != null &&
                                              employee.code != employee.id
                                          ? 'ID: ${employee.id} • Code: ${employee.code}'
                                          : 'ID: ${employee.id}';
                                      final subtitle = position != null
                                          ? '$position • $idPart'
                                          : idPart;
                                      final card = Card(
                                        elevation: 0,
                                        margin: EdgeInsets.zero,
                                        color: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          side: const BorderSide(
                                              color: Color(0xFFE2E8F0)),
                                        ),
                                        child: ListTile(
                                          leading: CircleAvatar(
                                            backgroundColor:
                                                const Color(0xFF0D9488)
                                                    .withValues(alpha: 0.1),
                                            child: const Icon(
                                              Icons.person_outline,
                                              color: Color(0xFF0D9488),
                                            ),
                                          ),
                                          title: Text(
                                            title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600),
                                          ),
                                          subtitle: Text(subtitle),
                                          trailing: Icon(
                                            hasFace
                                                ? Icons.verified_user_rounded
                                                : Icons.face_outlined,
                                            color: hasFace
                                                ? const Color(0xFF16A34A)
                                                : const Color(0xFF94A3B8),
                                          ),
                                          onTap: () {
                                            _employeeId.text =
                                                employee.code ?? employee.id;
                                            _openEmployeeDestination(
                                                employee, hasFace);
                                          },
                                        ),
                                      );

                                      if (!hasFace) return card;

                                      return _SwipeableEmployeeCard(
                                        onDelete: () =>
                                            _confirmAndDeleteFingerprint(
                                                employee),
                                        child: card,
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
}


class _SwipeableEmployeeCard extends StatefulWidget {
  const _SwipeableEmployeeCard({
    required this.child,
    required this.onDelete,
  });

  final Widget child;
  final Future<bool> Function() onDelete;

  @override
  State<_SwipeableEmployeeCard> createState() => _SwipeableEmployeeCardState();
}

class _SwipeableEmployeeCardState extends State<_SwipeableEmployeeCard> {
  double _dragOffset = 0;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == ui.TextDirection.rtl;

    return LayoutBuilder(
      builder: (context, constraints) {
        final actionWidth = constraints.maxWidth * 0.25;

        return Stack(
          alignment: AlignmentDirectional.centerEnd,
          children: [
            if (_dragOffset != 0)
              Positioned.fill(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: SizedBox(
                    width: actionWidth,
                    height: double.infinity,
                    child: Material(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          await widget.onDelete();
                          if (mounted) {
                            setState(() => _dragOffset = 0);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  AppStrings.deleteFingerprint,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            GestureDetector(
              onHorizontalDragUpdate: (details) {
                setState(() {
                  if (isRtl) {
                    _dragOffset =
                        (_dragOffset + details.delta.dx).clamp(0.0, actionWidth);
                  } else {
                    _dragOffset = (_dragOffset + details.delta.dx)
                        .clamp(-actionWidth, 0.0);
                  }
                });
              },
              onHorizontalDragEnd: (_) {
                setState(() {
                  final threshold = actionWidth * 0.4;
                  if (isRtl) {
                    _dragOffset = _dragOffset >= threshold ? actionWidth : 0.0;
                  } else {
                    _dragOffset =
                        _dragOffset <= -threshold ? -actionWidth : 0.0;
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                transform: Matrix4.translationValues(_dragOffset, 0, 0),
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }
}
