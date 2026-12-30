import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/leave_controller.dart';
import '../../core/utils/date_time_utils.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';
import 'leave_form_sheet.dart';

class LeaveView extends StatelessWidget {
  const LeaveView({super.key});

  Future<void> _openForm(BuildContext context) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const LeaveFormSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final leave = context.watch<LeaveController>();
    final balance = leave.balance;

    if (leave.isLoading && balance == null && leave.requests.isEmpty) {
      return const LoadingStateView(label: 'Loading leave workspace...');
    }

    return RefreshIndicator(
      onRefresh: leave.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (!leave.isOnline) ...[
            const OfflineBanner(pendingCount: 0),
            const SizedBox(height: 12),
          ],
          if (leave.errorMessage != null) ...[
            MessageBanner(
              message: leave.errorMessage!,
              isError: true,
              onDismiss: leave.clearMessages,
            ),
            const SizedBox(height: 12),
          ],
          if (leave.successMessage != null) ...[
            MessageBanner(
              message: leave.successMessage!,
              isError: false,
              onDismiss: leave.clearMessages,
            ),
            const SizedBox(height: 12),
          ],

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Leave Balance',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      FilledButton.icon(
                        onPressed: () => _openForm(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Apply'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _BalancePill(
                          label: 'Casual',
                          days: balance?.casualAvailable ?? 0,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BalancePill(
                          label: 'Sick',
                          days: balance?.sickAvailable ?? 0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Leave Requests (${leave.requests.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (leave.requests.isEmpty)
            const EmptyStateCard(
              icon: Icons.beach_access_outlined,
              title: 'No leave requests yet',
              message:
                  'Tap Apply to submit a Casual or Sick leave request. Previously loaded requests remain available offline.',
            )
          else
            ...leave.requests.map(
              (request) => Padding(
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
                              '${request.type.label} · ${request.days} day${request.days == 1 ? '' : 's'}',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            StatusBadge.leave(request.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${DateTimeUtils.formatShortDate(request.startDate)} → '
                          '${DateTimeUtils.formatShortDate(request.endDate)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          request.reason,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (request.serverMessage != null &&
                            request.serverMessage!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            request.serverMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BalancePill extends StatelessWidget {
  const _BalancePill({required this.label, required this.days});

  final String label;
  final int days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(
            '$days days',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
