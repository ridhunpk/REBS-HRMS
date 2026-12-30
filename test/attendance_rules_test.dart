import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebs_hrms/core/errors/app_exception.dart';
import 'package:rebs_hrms/models/attendance_record.dart';
import 'package:rebs_hrms/models/employee.dart';
import 'package:rebs_hrms/models/leave_models.dart';
import 'package:rebs_hrms/services/api/hrms_api_service.dart';
import 'package:rebs_hrms/services/connectivity/connectivity_service.dart';
import 'package:rebs_hrms/services/storage/local_storage.dart';
import 'package:rebs_hrms/services/sync/sync_engine.dart';
import 'package:rebs_hrms/services/validation/attendance_validator.dart';

class FakeLocalStorage implements LocalStorage {
  Employee? employee;
  List<AttendanceRecord> records = [];
  LeaveBalance? balance;
  List<LeaveRequest> leaveRequests = [];
  DateTime? lastSynced;
  final List<AttendanceEvent> _events = [];
  final Map<String, String> _meta = {};
  int _seq = 1;

  @override
  Future<void> init() async {}

  @override
  Future<void> clearAll() async {
    _events.clear();
    records.clear();
    _meta.clear();
  }

  @override
  Future<AttendanceEvent> enqueueEvent(AttendanceEvent event) async {
    final saved = event.copyWith(sequence: _seq++);
    _events.add(saved);
    return saved;
  }

  @override
  Future<List<AttendanceEvent>> getAllEvents() async =>
      List<AttendanceEvent>.from(_events)
        ..sort((a, b) => (a.sequence ?? 0).compareTo(b.sequence ?? 0));

  @override
  Future<List<AttendanceRecord>> getAttendanceRecords() async => records;

  @override
  Future<Employee?> getEmployee() async => employee;

  @override
  Future<DateTime?> getLastSyncedAt() async => lastSynced;

  @override
  Future<LeaveBalance?> getLeaveBalance() async => balance;

  @override
  Future<List<LeaveRequest>> getLeaveRequests() async => leaveRequests;

  @override
  Future<String?> getMeta(String key) async => _meta[key];

  @override
  Future<List<AttendanceEvent>> getPendingEvents() async => (await getAllEvents())
      .where((e) => e.syncStatus == SyncStatus.pending)
      .toList();

  @override
  Future<void> saveAttendanceRecords(List<AttendanceRecord> records) async {
    this.records = records;
  }

  @override
  Future<void> saveEmployee(Employee employee) async {
    this.employee = employee;
  }

  @override
  Future<void> saveLeaveBalance(LeaveBalance balance) async {
    this.balance = balance;
  }

  @override
  Future<void> saveLeaveRequests(List<LeaveRequest> requests) async {
    leaveRequests = requests;
  }

  @override
  Future<void> setLastSyncedAt(DateTime timestampUtc) async {
    lastSynced = timestampUtc;
  }

  @override
  Future<void> setMeta(String key, String value) async {
    _meta[key] = value;
  }

  @override
  Future<void> updateEvent(AttendanceEvent event) async {
    final idx = _events.indexWhere((e) => e.eventId == event.eventId);
    if (idx != -1) {
      _events[idx] = event;
    }
  }
}

class FakeConnectivity implements ConnectivityService {
  FakeConnectivity({this.online = true});
  bool online;
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;
}

class FakeIdempotentApi implements HrmsApiService {
  final List<String> submittedEventOrder = [];
  final Map<String, AttendanceEventResponse> serverAcceptedByEventId = {};
  bool timeoutOnNextCallAfterAccept = false;
  ConflictException? conflictOnNextCall;

  @override
  Future<AttendanceEventResponse> submitAttendanceEvent(
    AttendanceEvent event,
  ) async {
    submittedEventOrder.add('${event.type.wireValue}:${event.eventId}');

    if (conflictOnNextCall != null) {
      final err = conflictOnNextCall!;
      conflictOnNextCall = null;
      throw err;
    }

    // Deduplicate on server by eventId.
    final existing = serverAcceptedByEventId[event.eventId];
    if (existing != null) {
      return AttendanceEventResponse(
        recordId: existing.recordId,
        deduplicated: true,
        message: 'Deduplicated',
      );
    }

    final response = AttendanceEventResponse(
      recordId: 'ATT-${serverAcceptedByEventId.length + 1}',
      deduplicated: false,
      message: 'Accepted',
    );
    serverAcceptedByEventId[event.eventId] = response;

    if (timeoutOnNextCallAfterAccept) {
      timeoutOnNextCallAfterAccept = false;
      throw const ApiTimeoutException();
    }

    return response;
  }

  @override
  Future<List<AttendanceRecord>> fetchAttendance(String month) async => [];

  @override
  Future<Employee> fetchEmployee() => throw UnimplementedError();

  @override
  Future<LeaveBalance> fetchLeaveBalance() => throw UnimplementedError();

  @override
  Future<List<LeaveRequest>> fetchLeaveRequests() => throw UnimplementedError();

  @override
  Future<void> resetMockServer() async {}

  @override
  Future<LeaveRequest> submitLeaveRequest({
    required LeaveType type,
    required String startDate,
    required String endDate,
    required String reason,
  }) => throw UnimplementedError();
}

void main() {
  group('Attendance business rules', () {
    test('Check-out without check-in is rejected', () {
      final error = AttendanceValidator.validateTransition(
        currentStatus: TodayAttendanceStatus.notCheckedIn,
        type: AttendanceEventType.checkOut,
      );
      expect(error, isNotNull);
      expect(error, contains('before checking in'));
    });

    test('Second check-in on same day is rejected', () {
      final error = AttendanceValidator.validateTransition(
        currentStatus: TodayAttendanceStatus.checkedIn,
        type: AttendanceEventType.checkIn,
      );
      expect(error, isNotNull);
    });
  });

  group('Offline queue & idempotent sync', () {
    test('Pending attendance survives persistence and syncs in FIFO order', () async {
      final storage = FakeLocalStorage();
      final connectivity = FakeConnectivity(online: false);
      final api = FakeIdempotentApi();

      await storage.enqueueEvent(
        AttendanceEvent(
          eventId: 'evt-1',
          employeeId: 'EMP-1042',
          dateKey: '2026-12-30',
          type: AttendanceEventType.checkIn,
          timestampUtc: DateTime.utc(2026, 12, 30, 3, 45),
          latitude: 12.9716,
          longitude: 77.5946,
          syncStatus: SyncStatus.pending,
        ),
      );
      await storage.enqueueEvent(
        AttendanceEvent(
          eventId: 'evt-2',
          employeeId: 'EMP-1042',
          dateKey: '2026-12-30',
          type: AttendanceEventType.checkOut,
          timestampUtc: DateTime.utc(2026, 12, 30, 12, 30),
          latitude: 12.9716,
          longitude: 77.5946,
          syncStatus: SyncStatus.pending,
        ),
      );

      // Simulate app restart with a fresh SyncEngine pointing to persisted storage.
      connectivity.online = true;
      final restartedEngine = SyncEngine(
        apiService: api,
        storage: storage,
        connectivityService: connectivity,
      );

      final result = await restartedEngine.syncPendingEvents();
      expect(result.syncedCount, 2);
      expect(result.rejectedCount, 0);
      expect(api.submittedEventOrder, [
        'CHECK_IN:evt-1',
        'CHECK_OUT:evt-2',
      ]);
      final persisted = await storage.getAllEvents();
      expect(
        persisted.every((e) => e.syncStatus == SyncStatus.synced),
        isTrue,
      );
    });

    test('Repeated retry after timeout does not create duplicate attendance', () async {
      final storage = FakeLocalStorage();
      final connectivity = FakeConnectivity(online: true);
      final api = FakeIdempotentApi()..timeoutOnNextCallAfterAccept = true;

      await storage.enqueueEvent(
        AttendanceEvent(
          eventId: 'evt-idempotent-1',
          employeeId: 'EMP-1042',
          dateKey: '2026-12-30',
          type: AttendanceEventType.checkIn,
          timestampUtc: DateTime.utc(2026, 12, 30, 3, 45),
          latitude: 12.9716,
          longitude: 77.5946,
          syncStatus: SyncStatus.pending,
        ),
      );

      final engine = SyncEngine(
        apiService: api,
        storage: storage,
        connectivityService: connectivity,
      );

      // First attempt: server accepted, client timed out.
      final first = await engine.syncPendingEvents();
      expect(first.failedCount, 1);
      final afterTimeout = await storage.getPendingEvents();
      expect(afterTimeout.length, 1);
      expect(afterTimeout.first.retryCount, 1);

      // Retry with the same eventId: server deduplicates cleanly.
      final second = await engine.syncPendingEvents();
      expect(second.syncedCount, 1);
      expect(api.serverAcceptedByEventId.length, 1);
      expect(await storage.getPendingEvents(), isEmpty);
    });
  });
}
