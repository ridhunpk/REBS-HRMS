import 'package:flutter/material.dart';

import '../../models/attendance_record.dart';
import '../../models/leave_models.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;

  factory StatusBadge.sync(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF14532D),
          background: const Color(0xFFDCFCE7),
          icon: Icons.cloud_done_outlined,
        );
      case SyncStatus.pending:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF92400E),
          background: const Color(0xFFFEF3C7),
          icon: Icons.sync_outlined,
        );
      case SyncStatus.rejected:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF991B1B),
          background: const Color(0xFFFEE2E2),
          icon: Icons.error_outline,
        );
    }
  }

  factory StatusBadge.leave(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.approved:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF14532D),
          background: const Color(0xFFDCFCE7),
          icon: Icons.check_circle_outline,
        );
      case LeaveStatus.pending:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF1E40AF),
          background: const Color(0xFFDBEAFE),
          icon: Icons.schedule,
        );
      case LeaveStatus.rejected:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF991B1B),
          background: const Color(0xFFFEE2E2),
          icon: Icons.cancel_outlined,
        );
    }
  }

  factory StatusBadge.today(TodayAttendanceStatus status) {
    switch (status) {
      case TodayAttendanceStatus.checkedIn:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF14532D),
          background: const Color(0xFFDCFCE7),
          icon: Icons.login,
        );
      case TodayAttendanceStatus.checkedOut:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF0F4C81),
          background: const Color(0xFFE0F2FE),
          icon: Icons.logout,
        );
      case TodayAttendanceStatus.notCheckedIn:
        return StatusBadge(
          label: status.label,
          foreground: const Color(0xFF475569),
          background: const Color(0xFFF1F5F9),
          icon: Icons.timelapse,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
