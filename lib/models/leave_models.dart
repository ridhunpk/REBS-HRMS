import '../core/utils/date_time_utils.dart';

enum LeaveType {
  casual('CASUAL', 'Casual'),
  sick('SICK', 'Sick');

  const LeaveType(this.wireValue, this.label);
  final String wireValue;
  final String label;

  static LeaveType fromWire(String? value) {
    return value?.toUpperCase() == 'SICK' ? LeaveType.sick : LeaveType.casual;
  }
}

enum LeaveStatus {
  pending('PENDING', 'Pending'),
  approved('APPROVED', 'Approved'),
  rejected('REJECTED', 'Rejected');

  const LeaveStatus(this.wireValue, this.label);
  final String wireValue;
  final String label;

  static LeaveStatus fromWire(String? value) {
    switch (value?.toUpperCase()) {
      case 'APPROVED':
        return LeaveStatus.approved;
      case 'REJECTED':
        return LeaveStatus.rejected;
      default:
        return LeaveStatus.pending;
    }
  }
}

class LeaveBalance {
  const LeaveBalance({
    required this.casualAvailable,
    required this.sickAvailable,
    required this.totalAllocated,
  });

  final int casualAvailable;
  final int sickAvailable;
  final int totalAllocated;

  int get totalAvailable => casualAvailable + sickAvailable;

  int availableFor(LeaveType type) =>
      type == LeaveType.casual ? casualAvailable : sickAvailable;

  factory LeaveBalance.fromJson(Map<String, dynamic> json) {
    final casual = (json['casual'] as num?)?.toInt() ?? 0;
    final sick = (json['sick'] as num?)?.toInt() ?? 0;
    return LeaveBalance(
      casualAvailable: casual,
      sickAvailable: sick,
      totalAllocated:
          (json['totalAllocated'] as num?)?.toInt() ?? (casual + sick),
    );
  }

  Map<String, dynamic> toJson() => {
    'casual': casualAvailable,
    'sick': sickAvailable,
    'totalAllocated': totalAllocated,
  };
}

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.reason,
    required this.status,
    required this.createdAtUtc,
    this.serverMessage,
  });

  final String id;
  final LeaveType type;
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final String reason;
  final LeaveStatus status;
  final DateTime createdAtUtc;
  final String? serverMessage;

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    final start =
        DateTimeUtils.parseDateKey(json['startDate'] as String?) ??
        DateTimeUtils.dateOnly(DateTime.now());
    final end =
        DateTimeUtils.parseDateKey(json['endDate'] as String?) ?? start;
    return LeaveRequest(
      id: (json['id'] as String?) ?? '',
      type: LeaveType.fromWire(json['type'] as String?),
      startDate: start,
      endDate: end,
      days:
          (json['days'] as num?)?.toInt() ??
          DateTimeUtils.inclusiveDayCount(start, end),
      reason: (json['reason'] as String?) ?? '',
      status: LeaveStatus.fromWire(json['status'] as String?),
      createdAtUtc: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String).toUtc()
          : DateTime.now().toUtc(),
      serverMessage: json['serverMessage'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.wireValue,
    'startDate': DateTimeUtils.formatDateKey(startDate),
    'endDate': DateTimeUtils.formatDateKey(endDate),
    'days': days,
    'reason': reason,
    'status': status.wireValue,
    'createdAt': createdAtUtc.toUtc().toIso8601String(),
    if (serverMessage != null) 'serverMessage': serverMessage,
  };
}
