import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../../models/attendance_record.dart';
import '../../models/employee.dart';
import '../../models/leave_models.dart';
import 'local_storage.dart';

/// Hive implementation of [LocalStorage].
///
/// Uses three lightweight key-value boxes:
/// - `kv_cache`: employee profile, leave balance/requests, metadata, sequence counter
/// - `attendance_records`: daily summaries keyed by `YYYY-MM-DD`
/// - `attendance_events`: idempotent event queue keyed by unique `eventId`
///
/// Why Hive:
/// - Fast, pure-Dart embedded NoSQL storage with zero SQL boilerplate.
/// - Keying events by `eventId` prevents duplicate local queue entries.
/// - A persisted monotonic `event_seq` counter maintains strict FIFO sync order.
class HiveStorage implements LocalStorage {
  HiveStorage({this.subDir});

  final String? subDir;

  static const String _metaBoxName = 'kv_cache';
  static const String _recordsBoxName = 'attendance_records';
  static const String _eventsBoxName = 'attendance_events';
  static const String _seqKey = '_event_sequence_counter';

  Box<String>? _metaBox;
  Box<String>? _recordsBox;
  Box<String>? _eventsBox;

  Box<String> get _meta {
    final box = _metaBox;
    if (box == null) {
      throw StateError('HiveStorage.init() must be called before use.');
    }
    return box;
  }

  Box<String> get _records {
    final box = _recordsBox;
    if (box == null) {
      throw StateError('HiveStorage.init() must be called before use.');
    }
    return box;
  }

  Box<String> get _events {
    final box = _eventsBox;
    if (box == null) {
      throw StateError('HiveStorage.init() must be called before use.');
    }
    return box;
  }

  @override
  Future<void> init() async {
    if (_metaBox != null && _recordsBox != null && _eventsBox != null) return;
    await Hive.initFlutter(subDir);
    _metaBox = await Hive.openBox<String>(_metaBoxName);
    _recordsBox = await Hive.openBox<String>(_recordsBoxName);
    _eventsBox = await Hive.openBox<String>(_eventsBoxName);
  }

  @override
  Future<void> setMeta(String key, String value) async {
    await _meta.put(key, value);
  }

  @override
  Future<String?> getMeta(String key) async => _meta.get(key);

  @override
  Future<void> saveEmployee(Employee employee) =>
      setMeta('employee', jsonEncode(employee.toJson()));

  @override
  Future<Employee?> getEmployee() async {
    final raw = await getMeta('employee');
    if (raw == null) return null;
    return Employee.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> saveAttendanceRecords(List<AttendanceRecord> records) async {
    final entries = <String, String>{
      for (final record in records) record.dateKey: jsonEncode(record.toJson()),
    };
    await _records.putAll(entries);
  }

  @override
  Future<List<AttendanceRecord>> getAttendanceRecords() async {
    final records = _records.values
        .map(
          (raw) => AttendanceRecord.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          ),
        )
        .toList();
    records.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return records;
  }

  @override
  Future<void> saveLeaveBalance(LeaveBalance balance) =>
      setMeta('leave_balance', jsonEncode(balance.toJson()));

  @override
  Future<LeaveBalance?> getLeaveBalance() async {
    final raw = await getMeta('leave_balance');
    if (raw == null) return null;
    return LeaveBalance.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> saveLeaveRequests(List<LeaveRequest> requests) => setMeta(
    'leave_requests',
    jsonEncode(requests.map((r) => r.toJson()).toList()),
  );

  @override
  Future<List<LeaveRequest>> getLeaveRequests() async {
    final raw = await getMeta('leave_requests');
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(LeaveRequest.fromJson)
        .toList();
  }

  @override
  Future<void> setLastSyncedAt(DateTime timestampUtc) =>
      setMeta('last_synced_at', timestampUtc.toUtc().toIso8601String());

  @override
  Future<DateTime?> getLastSyncedAt() async {
    final raw = await getMeta('last_synced_at');
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  @override
  Future<AttendanceEvent> enqueueEvent(AttendanceEvent event) async {
    if (_events.containsKey(event.eventId)) {
      throw StateError(
        'Duplicate attendance eventId rejected by HiveStorage: ${event.eventId}',
      );
    }

    final currentSeq = int.tryParse(_meta.get(_seqKey) ?? '') ?? 0;
    final nextSeq = currentSeq + 1;
    final stored = event.copyWith(sequence: nextSeq);

    await _meta.put(_seqKey, nextSeq.toString());
    await _events.put(stored.eventId, jsonEncode(stored.toDbMap()));
    return stored;
  }

  @override
  Future<void> updateEvent(AttendanceEvent event) async {
    if (!_events.containsKey(event.eventId)) return;
    await _events.put(event.eventId, jsonEncode(event.toDbMap()));
  }

  @override
  Future<List<AttendanceEvent>> getAllEvents() async {
    final events = _events.values
        .map(
          (raw) => AttendanceEvent.fromDbMap(
            jsonDecode(raw) as Map<String, Object?>,
          ),
        )
        .toList();
    events.sort((a, b) => (a.sequence ?? 0).compareTo(b.sequence ?? 0));
    return events;
  }

  @override
  Future<List<AttendanceEvent>> getPendingEvents() async {
    final all = await getAllEvents();
    return all.where((e) => e.syncStatus == SyncStatus.pending).toList();
  }

  @override
  Future<void> clearAll() async {
    await _meta.clear();
    await _records.clear();
    await _events.clear();
  }
}
