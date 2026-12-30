import '../../core/utils/date_time_utils.dart';
import '../../models/leave_models.dart';

class LeaveValidationResult {
  const LeaveValidationResult({
    this.startDateError,
    this.endDateError,
    this.reasonError,
    this.balanceError,
    this.overlapError,
    this.requestedDays = 0,
  });

  final String? startDateError;
  final String? endDateError;
  final String? reasonError;
  final String? balanceError;
  final String? overlapError;
  final int requestedDays;

  bool get isValid =>
      startDateError == null &&
      endDateError == null &&
      reasonError == null &&
      balanceError == null &&
      overlapError == null;

  String? get firstError =>
      startDateError ??
      endDateError ??
      overlapError ??
      balanceError ??
      reasonError;
}

/// Pure business-rule validator for leave applications.
class LeaveValidator {
  LeaveValidator._();

  static LeaveValidationResult validate({
    required LeaveType type,
    required DateTime? startDate,
    required DateTime? endDate,
    required String reason,
    required DateTime companyToday,
    required LeaveBalance? balance,
    required List<LeaveRequest> existingRequests,
  }) {
    String? startError;
    String? endError;
    String? reasonError;
    String? balanceError;
    String? overlapError;
    var days = 0;

    final today = DateTimeUtils.dateOnly(companyToday);

    if (startDate == null) {
      startError = 'Please select a start date.';
    } else if (DateTimeUtils.dateOnly(startDate).isBefore(today)) {
      startError = 'Start date cannot be before today (${DateTimeUtils.formatDateKey(today)}).';
    }

    if (endDate == null) {
      endError = 'Please select an end date.';
    } else if (startDate != null &&
        DateTimeUtils.dateOnly(endDate).isBefore(
          DateTimeUtils.dateOnly(startDate),
        )) {
      endError = 'End date cannot be before the start date.';
    }

    final nonWhitespaceLength = reason.replaceAll(RegExp(r'\s+'), '').length;
    if (nonWhitespaceLength < 10) {
      reasonError = 'Reason must contain at least 10 non-whitespace characters.';
    }

    if (startDate != null && endDate != null && endError == null) {
      days = DateTimeUtils.inclusiveDayCount(startDate, endDate);

      if (balance != null) {
        final available = balance.availableFor(type);
        if (days > available) {
          balanceError =
              'Requested $days day${days == 1 ? '' : 's'} exceeds available '
              '${type.label} leave balance ($available day${available == 1 ? '' : 's'}).';
        }
      }

      for (final existing in existingRequests) {
        if (existing.status == LeaveStatus.rejected) continue;
        if (DateTimeUtils.rangesOverlap(
          startDate,
          endDate,
          existing.startDate,
          existing.endDate,
        )) {
          overlapError =
              'Selected dates overlap an existing ${existing.status.label} request '
              '(${DateTimeUtils.formatDateKey(existing.startDate)} to '
              '${DateTimeUtils.formatDateKey(existing.endDate)}).';
          break;
        }
      }
    }

    return LeaveValidationResult(
      startDateError: startError,
      endDateError: endError,
      reasonError: reasonError,
      balanceError: balanceError,
      overlapError: overlapError,
      requestedDays: days,
    );
  }
}
