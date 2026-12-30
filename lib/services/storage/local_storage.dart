import '../../models/attendance_record.dart';
import '../../models/employee.dart';
import '../../models/leave_models.dart';

/// Persistence contract for offline cache and ordered attendance event queue.
abstract class LocalStorage {
  Future<void> init();

  Future<void> saveEmployee(Employee employee);
  Future<Employee?> getEmployee();

  Future<void> saveAttendanceRecords(List<AttendanceRecord> records);
  Future<List<AttendanceRecord>> getAttendanceRecords();

  Future<void> saveLeaveBalance(LeaveBalance balance);
  Future<LeaveBalance?> getLeaveBalance();

  Future<void> saveLeaveRequests(List<LeaveRequest> requests);
  Future<List<LeaveRequest>> getLeaveRequests();

  Future<void> setLastSyncedAt(DateTime timestampUtc);
  Future<DateTime?> getLastSyncedAt();

  /// Enqueues an attendance event preserving insertion order via `sequence`.
  Future<AttendanceEvent> enqueueEvent(AttendanceEvent event);

  /// Updates an existing event by its unique `eventId`.
  Future<void> updateEvent(AttendanceEvent event);

  /// All events ordered chronologically by insertion sequence.
  Future<List<AttendanceEvent>> getAllEvents();

  /// Pending events in strict FIFO order for deterministic synchronization.
  Future<List<AttendanceEvent>> getPendingEvents();

  /// Removes a single rejected event or clears synced history if requested.
  Future<void> clearAll();

  /// Saves arbitrary key/value configuration (e.g., mock URL, scenario).
  Future<void> setMeta(String key, String value);
  Future<String?> getMeta(String key);
}
