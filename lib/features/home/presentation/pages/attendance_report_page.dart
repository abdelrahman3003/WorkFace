import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/service_locator.dart';
import '../../data/models/attendance_report.dart';
import '../../data/models/employee.dart';
import '../cubit/attendance_report/attendance_report_cubit.dart';

class AttendanceReportPage extends StatelessWidget {
  const AttendanceReportPage({super.key, this.initialEmployee});
  final Employee? initialEmployee;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<AttendanceReportCubit>(param1: initialEmployee)..initialize(),
      child: const _AttendanceReportView(),
    );
  }
}

class _AttendanceReportView extends StatelessWidget {
  const _AttendanceReportView();

  Future<void> _pickDate(
    BuildContext context, {
    required DateTime initial,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = context.locale.languageCode;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: AppBar(
        title: Text(AppStrings.attendanceReport),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: BlocBuilder<AttendanceReportCubit, AttendanceReportState>(
          builder: (context, state) {
            final cubit = context.read<AttendanceReportCubit>();

            final (fromDate, toDate, selected) = switch (state) {
              AttendanceReportInitial(:final fromDate, :final toDate) => (
                  fromDate,
                  toDate,
                  null,
                ),
              AttendanceReportEmpty(:final fromDate, :final toDate) => (
                  fromDate,
                  toDate,
                  null,
                ),
              AttendanceReportReady(
                :final fromDate,
                :final toDate,
                :final selectedEmployee,
              ) =>
                (fromDate, toDate, selectedEmployee),
              AttendanceReportLoading(
                :final fromDate,
                :final toDate,
                :final selectedEmployee,
              ) =>
                (fromDate, toDate, selectedEmployee),
              AttendanceReportLoaded(
                :final fromDate,
                :final toDate,
                :final selectedEmployee,
              ) =>
                (fromDate, toDate, selectedEmployee),
              AttendanceReportError(
                :final fromDate,
                :final toDate,
                :final selectedEmployee,
              ) =>
                (fromDate, toDate, selectedEmployee),
            };

            final fromStr = DateFormat('yyyy-MM-dd', 'en').format(fromDate);
            final toStr = DateFormat('yyyy-MM-dd', 'en').format(toDate);

            final employeeName = selected?.localizedName(langCode);
            final employeeLabel = selected == null
                ? ''
                : employeeName != null
                    ? '$employeeName (${selected.code ?? selected.id})'
                    : 'ID: ${selected.code ?? selected.id}';

            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (employeeLabel.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(
                              Icons.person_outline,
                              size: 20,
                              color: Color(0xFF0D9488),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                employeeLabel,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F172A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: _DateFilterButton(
                              label: AppStrings.fromDate,
                              dateText: fromStr,
                              onPressed: () => _pickDate(
                                context,
                                initial: fromDate,
                                onSelected: cubit.setFromDate,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _DateFilterButton(
                              label: AppStrings.toDate,
                              dateText: toStr,
                              onPressed: () => _pickDate(
                                context,
                                initial: toDate,
                                onSelected: cubit.setToDate,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: state is AttendanceReportLoading
                              ? null
                              : cubit.loadReport,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0D9488),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              AppStrings.loadReport,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _buildBody(state),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(AttendanceReportState state) {
    if (state is AttendanceReportLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is AttendanceReportError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            state.errorMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFDC2626),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    if (state is! AttendanceReportLoaded) {
      return Center(child: Text(AppStrings.noReportData));
    }

    final report = state.report;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        _SummaryGrid(summary: report.summary),
        const SizedBox(height: 12),
        if (report.days.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text(AppStrings.noReportData)),
          )
        else
          ...report.days.map((day) => _DayCard(day: day)),
      ],
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});
  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final items = [
      _SummaryChip(
        label: AppStrings.presentDays,
        value: '${summary.presentDays}',
        color: const Color(0xFF16A34A),
      ),
      _SummaryChip(
        label: AppStrings.absentDays,
        value: '${summary.absentDays}',
        color: const Color(0xFFDC2626),
      ),
      _SummaryChip(
        label: AppStrings.vacationDays,
        value: '${summary.vacationDays}',
        color: const Color(0xFF0284C7),
      ),
      _SummaryChip(
        label: AppStrings.totalWorkMinutes,
        value: '${summary.totalWorkMinutes}',
        color: const Color(0xFF0D9488),
      ),
      _SummaryChip(
        label: AppStrings.latenessMinutes,
        value: '${summary.latenessMinutes}',
        color: const Color(0xFFD97706),
      ),
      _SummaryChip(
        label: AppStrings.earlyLeaveMinutes,
        value: '${summary.earlyLeaveMinutes}',
        color: const Color(0xFFD97706),
      ),
      _SummaryChip(
        label: AppStrings.overtimeMinutes,
        value: '${summary.overtimeMinutes}',
        color: const Color(0xFF7C3AED),
      ),
    ];

    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 3) {
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 8));
      }
      rows.add(
        Row(
          children: [
            Expanded(child: items[i]),
            const SizedBox(width: 8),
            Expanded(
              child: i + 1 < items.length ? items[i + 1] : const SizedBox(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: i + 2 < items.length ? items[i + 2] : const SizedBox(),
            ),
          ],
        ),
      );
    }

    return Column(children: rows);
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day});
  final AttendanceDay day;

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'present':
        return const Color(0xFF16A34A);
      case 'absent':
        return const Color(0xFFDC2626);
      case 'vacation':
      case 'permission':
      case 'mission':
        return const Color(0xFF0284C7);
      case 'weekend':
      case 'publicholiday':
        return const Color(0xFF64748B);
      case 'noshift':
      case 'futureday':
      default:
        return const Color(0xFF94A3B8);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(day.dayStatus);
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      day.dayDate,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    day.dayStatus,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (day.inTime != null || day.outTime != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${AppStrings.inTimeLabel}: ${day.inTime ?? '--'}',
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '${AppStrings.outTimeLabel}: ${day.outTime ?? '--'}',
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                  ),
                ],
              ),
            ],
            if (day.totalWorkMinutes > 0 ||
                day.latenessMinutes > 0 ||
                day.earlyLeaveMinutes > 0 ||
                day.overtimeMinutes > 0) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                children: [
                  if (day.totalWorkMinutes > 0)
                    Text(
                      '${AppStrings.totalWorkMinutes}: ${day.totalWorkMinutes}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  if (day.latenessMinutes > 0)
                    Text(
                      '${AppStrings.latenessMinutes}: ${day.latenessMinutes}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFFD97706)),
                    ),
                  if (day.earlyLeaveMinutes > 0)
                    Text(
                      '${AppStrings.earlyLeaveMinutes}: ${day.earlyLeaveMinutes}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFFD97706)),
                    ),
                  if (day.overtimeMinutes > 0)
                    Text(
                      '${AppStrings.overtimeMinutes}: ${day.overtimeMinutes}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF7C3AED)),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DateFilterButton extends StatelessWidget {
  const _DateFilterButton({
    required this.label,
    required this.dateText,
    required this.onPressed,
  });

  final String label;
  final String dateText;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.date_range_outlined,
              size: 16,
              color: Color(0xFF0D9488),
            ),
            const SizedBox(width: 6),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
                Text(
                  dateText,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
