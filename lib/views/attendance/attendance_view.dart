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
                      FilledButton.icon(
                        onPressed:
                            controller.isSyncing ? null : controller.syncNow,
                        icon: controller.isSyncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync),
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
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (events.isEmpty)
            const EmptyStateCard(
              icon: Icons.queue_outlined,
              title: 'No local events queued',
              message:
                  'Check-in and check-out events captured on this device appear here with their sync status and idempotency key.',
            )
          else
            ...events.map(
              (event) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${event.type.label} · ${event.dateKey}',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            StatusBadge.sync(event.syncStatus),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Time: ${DateTimeUtils.formatTime(event.timestampUtc, offset)}  ·  '
                          'GPS: ${event.latitude.toStringAsFixed(5)}, ${event.longitude.toStringAsFixed(5)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Event ID: ${event.eventId.substring(0, 13)}…  ·  Retries: ${event.retryCount}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (event.errorMessage != null &&
                            event.errorMessage!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            event.errorMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: event.syncStatus == SyncStatus.rejected
                                  ? Theme.of(context).colorScheme.error
                                  : const Color(0xFF92400E),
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
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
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
