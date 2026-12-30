import 'package:flutter_test/flutter_test.dart';
import 'package:rebs_hrms/models/leave_models.dart';
import 'package:rebs_hrms/services/validation/leave_validator.dart';

void main() {
  final today = DateTime(2026, 12, 30);
  const balance = LeaveBalance(
    casualAvailable: 5,
    sickAvailable: 4,
    totalAllocated: 9,
  );

  final existing = [
    LeaveRequest(
      id: 'LV-1',
      type: LeaveType.casual,
      startDate: DateTime(2027, 1, 5),
      endDate: DateTime(2027, 1, 7),
      days: 3,
      reason: 'Family travel already requested.',
      status: LeaveStatus.pending,
      createdAtUtc: DateTime.utc(2026, 12, 20),
    ),
    LeaveRequest(
      id: 'LV-2',
      type: LeaveType.sick,
      startDate: DateTime(2027, 1, 12),
      endDate: DateTime(2027, 1, 13),
      days: 2,
      reason: 'Previously rejected leave request.',
      status: LeaveStatus.rejected,
      createdAtUtc: DateTime.utc(2026, 12, 21),
    ),
  ];

  test('Overlapping leave dates with pending request are rejected', () {
    final result = LeaveValidator.validate(
      type: LeaveType.casual,
      startDate: DateTime(2027, 1, 6),
      endDate: DateTime(2027, 1, 8),
      reason: 'Need two days off for personal errands.',
      companyToday: today,
      balance: balance,
      existingRequests: existing,
    );
    expect(result.isValid, isFalse);
    expect(result.overlapError, isNotNull);
  });

  test('Dates overlapping only a rejected request are allowed', () {
    final result = LeaveValidator.validate(
      type: LeaveType.casual,
      startDate: DateTime(2027, 1, 12),
      endDate: DateTime(2027, 1, 13),
      reason: 'Need two days off for personal errands.',
      companyToday: today,
      balance: balance,
      existingRequests: existing,
    );
    expect(result.isValid, isTrue);
    expect(result.requestedDays, 2);
  });

  test('Reason with fewer than 10 non-whitespace characters is rejected', () {
    final result = LeaveValidator.validate(
      type: LeaveType.casual,
      startDate: DateTime(2027, 1, 20),
      endDate: DateTime(2027, 1, 20),
      reason: '   short  ',
      companyToday: today,
      balance: balance,
      existingRequests: existing,
    );
    expect(result.isValid, isFalse);
    expect(result.reasonError, isNotNull);
  });

  test('Request exceeding available balance is rejected', () {
    final result = LeaveValidator.validate(
      type: LeaveType.sick,
      startDate: DateTime(2027, 1, 20),
      endDate: DateTime(2027, 1, 25),
      reason: 'Recovering from minor medical procedure.',
      companyToday: today,
      balance: balance,
      existingRequests: existing,
    );
    expect(result.isValid, isFalse);
    expect(result.balanceError, isNotNull);
  });
}
