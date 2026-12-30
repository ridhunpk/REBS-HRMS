import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/attendance_controller.dart';
import '../../controllers/leave_controller.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/attendance_record.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceController>();
    final leave = context.watch<LeaveController>();

    if (attendance.isLoading && attendance.employee == null) {
      return const LoadingStateView(label: 'Loading employee dashboard...');
    }

    if (attendance.errorMessage != null && attendance.employee == null) {
      return ErrorStateView(
        message: attendance.errorMessage!,
        onRetry: () {
          attendance.refreshDashboard();
          leave.refresh();
        },
      );
    }

    final employee = attendance.employee;
    final office = attendance.effectiveOffice;
    final todayRecord = attendance.todayRecord;
    final todayStatus = attendance.todayStatus;
    final latestRecords = attendance.latestFiveRecords;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          attendance.refreshDashboard(),
          leave.refresh(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (!attendance.isOnline) ...[
            OfflineBanner(
              pendingCount: attendance.pendingCount,
              isSyncing: attendance.isSyncing,
              onSyncNow: () => attendance.syncNow(),
            ),
            const SizedBox(height: 12),
          ],
          if (attendance.errorMessage != null) ...[
            MessageBanner(
              message: attendance.errorMessage!,
              isError: true,
              actionLabel:
                  attendance.lastLocationErrorKind ==
                          LocationErrorKind.permissionDeniedForever
                      ? 'Open App Settings'
                      : attendance.lastLocationErrorKind ==
                              LocationErrorKind.serviceDisabled
                          ? 'Open Location Settings'
                          : null,
              onAction:
                  attendance.lastLocationErrorKind ==
                          LocationErrorKind.permissionDeniedForever
                      ? attendance.openAppSettings
                      : attendance.lastLocationErrorKind ==
                              LocationErrorKind.serviceDisabled
                          ? attendance.openLocationSettings
                          : null,
              onDismiss: attendance.clearMessages,
            ),
            const SizedBox(height: 12),
          ],
          if (attendance.statusMessage != null) ...[
            MessageBanner(
              message: attendance.statusMessage!,
              isError: false,
              onDismiss: attendance.clearMessages,
            ),
            const SizedBox(height: 12),
          ],

          // Employee header card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.primaryContainer,
                    child: Text(
                      (employee?.name ?? 'E').substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          employee?.name ?? 'Offline Employee',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${employee?.id ?? 'EMP-1042'} · ${employee?.department ?? 'Engineering'}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${office.name} · ${office.timezoneName}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Today's attendance action card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Today's Attendance",
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge.today(todayStatus),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          label: 'Check In',
                          value: DateTimeUtils.formatTime(
                            todayRecord?.checkInUtc,
                            office.timezoneOffset,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'Check Out',
                          value: DateTimeUtils.formatTime(
                            todayRecord?.checkOutUtc,
                            office.timezoneOffset,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'Elapsed',
                          value: DateTimeUtils.formatDuration(
                            attendance.elapsedWorkingDuration,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (todayRecord != null &&
                      todayRecord.syncStatus != SyncStatus.synced) ...[
                    const SizedBox(height: 10),
                    StatusBadge.sync(todayRecord.syncStatus),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              (attendance.isSubmitting ||
                                      todayStatus !=
                                          TodayAttendanceStatus.notCheckedIn)
                                  ? null
                                  : attendance.checkIn,
                          icon: attendance.isSubmitting &&
                                  todayStatus ==
                                      TodayAttendanceStatus.notCheckedIn
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.login),
                          label: const Text('Check In'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              (attendance.isSubmitting ||
                                      todayStatus !=
                                          TodayAttendanceStatus.checkedIn)
                                  ? null
                                  : attendance.checkOut,
                          icon: const Icon(Icons.logout),
                          label: const Text('Check Out'),
                        ),
                      ),
                    ],
                  ),
                  if (attendance.pendingCount > 0) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed:
                            attendance.isSyncing ? null : attendance.syncNow,
                        icon: attendance.isSyncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync),
                        label: Text(
                          'Sync Now (${attendance.pendingCount} pending)',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Leave balance card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available Leave Balance',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          label: 'Casual Leave',
                          value:
                              '${leave.balance?.casualAvailable ?? 0} days',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'Sick Leave',
                          value: '${leave.balance?.sickAvailable ?? 0} days',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'Total',
                          value: '${leave.balance?.totalAvailable ?? 0} days',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Latest five attendance records
          Row(
            children: [
              Expanded(
                child: Text(
                  'Latest Attendance (Last 5)',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (attendance.lastSyncedAtUtc != null) ...[
                const SizedBox(width: 8),
                Text(
                  'Updated ${DateTimeUtils.formatTime(attendance.lastSyncedAtUtc, office.timezoneOffset)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (latestRecords.isEmpty)
            const EmptyStateCard(
              icon: Icons.event_busy_outlined,
              title: 'No attendance records yet',
              message:
                  'Check in when you reach the office to start recording attendance.',
            )
          else
            ...latestRecords.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AttendanceRecordCard(
                  record: record,
                  offset: office.timezoneOffset,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceRecordCard extends StatelessWidget {
  const _AttendanceRecordCard({required this.record, required this.offset});

  final AttendanceRecord record;
  final Duration offset;

  @override
  Widget build(BuildContext context) {
    final parsed = DateTimeUtils.parseDateKey(record.dateKey);
    final label = parsed != null
        ? DateTimeUtils.formatShortDate(parsed)
        : record.dateKey;
    final duration = record.elapsedDuration(DateTime.now().toUtc());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'In: ${DateTimeUtils.formatTime(record.checkInUtc, offset)}  ·  '
                    'Out: ${DateTimeUtils.formatTime(record.checkOutUtc, offset)}  ·  '
                    '${DateTimeUtils.formatDurationCompact(duration)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (record.note != null && record.note!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      record.note!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge.sync(record.syncStatus),
          ],
        ),
      ),
    );
  }
}
