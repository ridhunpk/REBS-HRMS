import '../../models/attendance_record.dart';
import '../../models/employee.dart';
import '../../models/leave_models.dart';
import 'api_client.dart';

class AttendanceEventResponse {
  const AttendanceEventResponse({
    required this.recordId,
    required this.deduplicated,
    required this.message,
  });

  final String recordId;
  final bool deduplicated;
  final String message;

  factory AttendanceEventResponse.fromJson(Map<String, dynamic> json) {
    return AttendanceEventResponse(
      recordId: (json['recordId'] as String?) ?? '',
      deduplicated: (json['deduplicated'] as bool?) ?? false,
      message: (json['message'] as String?) ?? 'Attendance recorded.',
    );
  }
}

/// Abstract API contract so controllers and sync engine remain testable.
abstract class HrmsApiService {
  Future<Employee> fetchEmployee();
  Future<List<AttendanceRecord>> fetchAttendance(String month);
  Future<AttendanceEventResponse> submitAttendanceEvent(AttendanceEvent event);
  Future<LeaveBalance> fetchLeaveBalance();
  Future<List<LeaveRequest>> fetchLeaveRequests();
  Future<LeaveRequest> submitLeaveRequest({
    required LeaveType type,
    required String startDate,
    required String endDate,
    required String reason,
  });
  Future<void> resetMockServer();
}

class DioHrmsApiService implements HrmsApiService {
  DioHrmsApiService(this._client);

  final ApiClient _client;

  @override
  Future<Employee> fetchEmployee() async {
    final json = await _client.getJson('/employee/me');
    return Employee.fromJson(json);
  }

  @override
  Future<List<AttendanceRecord>> fetchAttendance(String month) async {
    final json = await _client.getJson(
      '/attendance',
      queryParameters: {'month': month},
    );
    final raw = (json['records'] as List<dynamic>?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AttendanceRecord.fromJson)
        .toList();
  }

  @override
  Future<AttendanceEventResponse> submitAttendanceEvent(
    AttendanceEvent event,
  ) async {
    final json = await _client.postJson(
      '/attendance/events',
      body: event.toApiPayload(),
      extraHeaders: {'Idempotency-Key': event.eventId},
    );
    return AttendanceEventResponse.fromJson(json);
  }

  @override
  Future<LeaveBalance> fetchLeaveBalance() async {
    final json = await _client.getJson('/leave/balance');
    return LeaveBalance.fromJson(json);
  }

  @override
  Future<List<LeaveRequest>> fetchLeaveRequests() async {
    final json = await _client.getJson('/leave/requests');
    final raw = (json['requests'] as List<dynamic>?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(LeaveRequest.fromJson)
        .toList();
  }

  @override
  Future<LeaveRequest> submitLeaveRequest({
    required LeaveType type,
    required String startDate,
    required String endDate,
    required String reason,
  }) async {
    final json = await _client.postJson(
      '/leave/requests',
      body: {
        'type': type.wireValue,
        'startDate': startDate,
        'endDate': endDate,
        'reason': reason,
      },
    );
    final requestJson =
        (json['request'] as Map<String, dynamic>?) ?? json;
    return LeaveRequest.fromJson(requestJson);
  }

  @override
  Future<void> resetMockServer() async {
    await _client.postJson('/mock/reset', body: const {});
  }
}
