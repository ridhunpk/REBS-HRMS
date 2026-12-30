import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/attendance_controller.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/attendance_record.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class AttendanceView extends StatelessWidget {
  const AttendanceView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AttendanceController>();
    final offset = controller.effectiveOffice.timezoneOffset;
    final events = controller.events.reversed.toList();
    final records = controller.mergedRecords;

    return RefreshIndicator(
      onRefresh: () => controller.refreshDashboard(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (!controller.isOnline) ...[
            OfflineBanner(
              pendingCount: controller.pendingCount,
              isSyncing: controller.isSyncing,
              onSyncNow: () => controller.syncNow(),
            ),
            const SizedBox(height: 12),
          ],
          if (controller.statusMessage != null) ...[
            MessageBanner(
              message: controller.statusMessage!,
              isError: false,
              onDismiss: controller.clearMessages,
            ),
            const SizedBox(height: 12),
          ],

          // Sync queue summary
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
                          'Offline Sync Queue',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        onPressed: controller.isSyncing
                            ? null
                            : controller.syncNow,
                        icon: controller.isSyncing
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync, size: 16),
                        label: const Text('Sync Now'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge.sync(SyncStatus.pending),
                      Text('${controller.pendingCount}'),
                      const SizedBox(width: 8),
                      StatusBadge.sync(SyncStatus.rejected),
                      Text('${controller.rejectedCount}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Recorded Events Log (${events.length})',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          if (events.isEmpty)
            const EmptyStateCard(
              icon: Icons.queue_outlined,
              title: 'No local events queued',
              message: 'Check-in and check-out events captured on this device appear here with their sync status and idempotency key.',
            )
          else
            ...events.map(
              (event) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${event.type.label} · ${event.dateKey}',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge.sync(event.syncStatus),
                          ],
                        ),
                        const Divider(height: 18),
                        _EventDetailRow(
                          label: 'Time',
                          value: DateTimeUtils.formatTime(
                            event.timestampUtc,
                            offset,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _EventDetailRow(
                          label: 'GPS',
                          value:
                              '${event.latitude.toStringAsFixed(5)}, ${event.longitude.toStringAsFixed(5)}',
                        ),
                        const SizedBox(height: 6),
                        _EventDetailRow(
                          label: 'Event ID',
                          value: '${event.eventId.substring(0, 13)}…',
                        ),
                        const SizedBox(height: 6),
                        _EventDetailRow(
                          label: 'Retries',
                          value: '${event.retryCount}',
                        ),
                        if (event.errorMessage != null &&
                            event.errorMessage!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: event.syncStatus == SyncStatus.rejected
                                  ? const Color(0xFFFEF2F2)
                                  : const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              event.errorMessage!,
                              style: TextStyle(
                                fontSize: 12,
                                color: event.syncStatus == SyncStatus.rejected
                                    ? Theme.of(context).colorScheme.error
                                    : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 16),
          Text(
            'Attendance History (${records.length})',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          if (records.isEmpty)
            const EmptyStateCard(
              icon: Icons.calendar_today_outlined,
              title: 'No history cached',
              message: 'Connect to the mock API to download monthly history.',
            )
          else
            ...records.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    title: Text(record.dateKey),
                    subtitle: Text(
                      'In: ${DateTimeUtils.formatTime(record.checkInUtc, offset)}  ·  '
                      'Out: ${DateTimeUtils.formatTime(record.checkOutUtc, offset)}',
                    ),
                    trailing: StatusBadge.sync(record.syncStatus),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EventDetailRow extends StatelessWidget {
  const _EventDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
