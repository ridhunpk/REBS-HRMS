enum AttendanceEventType {
  checkIn('CHECK_IN', 'Check In'),
  checkOut('CHECK_OUT', 'Check Out');

  const AttendanceEventType(this.wireValue, this.label);
  final String wireValue;
  final String label;

  static AttendanceEventType fromWire(String? value) {
    return value == 'CHECK_OUT'
        ? AttendanceEventType.checkOut
        : AttendanceEventType.checkIn;
  }
}

enum SyncStatus {
  pending('PENDING', 'Pending Sync'),
  synced('SYNCED', 'Synced'),
  rejected('REJECTED', 'Rejected');

  const SyncStatus(this.wireValue, this.label);
  final String wireValue;
  final String label;

  static SyncStatus fromWire(String? value) {
    switch (value) {
      case 'SYNCED':
        return SyncStatus.synced;
      case 'REJECTED':
        return SyncStatus.rejected;
      default:
        return SyncStatus.pending;
    }
  }
}

enum TodayAttendanceStatus {
  notCheckedIn('Not Checked In'),
  checkedIn('Checked In'),
  checkedOut('Checked Out');

  const TodayAttendanceStatus(this.label);
  final String label;
}

/// An immutable, idempotent attendance event stored locally in an ordered queue.
///
/// [eventId] is a client-generated UUIDv4 idempotency key sent on every retry
/// so the server can safely deduplicate repeated requests.
class AttendanceEvent {
  const AttendanceEvent({
    this.sequence,
    required this.eventId,
    required this.employeeId,
    required this.dateKey,
    required this.type,
    required this.timestampUtc,
    required this.latitude,
    required this.longitude,
    required this.syncStatus,
    this.retryCount = 0,
    this.errorMessage,
    this.serverRecordId,
    this.createdAtUtc,
    this.syncedAtUtc,
  });

  final int? sequence;
  final String eventId;
  final String employeeId;
  final String dateKey; // YYYY-MM-DD in company timezone
  final AttendanceEventType type;
  final DateTime timestampUtc;
  final double latitude;
  final double longitude;
  final SyncStatus syncStatus;
  final int retryCount;
  final String? errorMessage;
  final String? serverRecordId;
  final DateTime? createdAtUtc;
  final DateTime? syncedAtUtc;

  Map<String, dynamic> toApiPayload() => {
    'eventId': eventId,
    'employeeId': employeeId,
    'date': dateKey,
    'type': type.wireValue,
    'timestamp': timestampUtc.toUtc().toIso8601String(),
    'location': {'latitude': latitude, 'longitude': longitude},
  };

  Map<String, Object?> toDbMap() => {
    if (sequence != null) 'seq': sequence,
    'event_id': eventId,
    'employee_id': employeeId,
    'date_key': dateKey,
    'type': type.wireValue,
    'timestamp_utc': timestampUtc.toUtc().toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'sync_status': syncStatus.wireValue,
    'retry_count': retryCount,
    'error_message': errorMessage,
    'server_record_id': serverRecordId,
    'created_at_utc': (createdAtUtc ?? timestampUtc).toUtc().toIso8601String(),
    'synced_at_utc': syncedAtUtc?.toUtc().toIso8601String(),
  };

  factory AttendanceEvent.fromDbMap(Map<String, Object?> map) {
    return AttendanceEvent(
      sequence: map['seq'] as int?,
      eventId: map['event_id'] as String,
      employeeId: map['employee_id'] as String,
      dateKey: map['date_key'] as String,
      type: AttendanceEventType.fromWire(map['type'] as String?),
      timestampUtc: DateTime.parse(map['timestamp_utc'] as String).toUtc(),
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      syncStatus: SyncStatus.fromWire(map['sync_status'] as String?),
      retryCount: (map['retry_count'] as int?) ?? 0,
      errorMessage: map['error_message'] as String?,
      serverRecordId: map['server_record_id'] as String?,
      createdAtUtc: map['created_at_utc'] != null
          ? DateTime.parse(map['created_at_utc'] as String).toUtc()
          : null,
      syncedAtUtc: map['synced_at_utc'] != null
          ? DateTime.parse(map['synced_at_utc'] as String).toUtc()
          : null,
    );
  }

  AttendanceEvent copyWith({
    int? sequence,
    SyncStatus? syncStatus,
    int? retryCount,
    String? errorMessage,
    bool clearError = false,
    String? serverRecordId,
    DateTime? syncedAtUtc,
  }) {
    return AttendanceEvent(
      sequence: sequence ?? this.sequence,
      eventId: eventId,
      employeeId: employeeId,
      dateKey: dateKey,
      type: type,
      timestampUtc: timestampUtc,
      latitude: latitude,
      longitude: longitude,
      syncStatus: syncStatus ?? this.syncStatus,
      retryCount: retryCount ?? this.retryCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      serverRecordId: serverRecordId ?? this.serverRecordId,
      createdAtUtc: createdAtUtc,
      syncedAtUtc: syncedAtUtc ?? this.syncedAtUtc,
    );
  }
}

/// Aggregated daily attendance record returned by `/attendance?month=YYYY-MM`
/// and merged with local pending/rejected events for offline-first display.
class AttendanceRecord {
  const AttendanceRecord({
    required this.dateKey,
    this.checkInUtc,
    this.checkOutUtc,
    this.syncStatus = SyncStatus.synced,
    this.statusLabel = 'Present',
    this.note,
  });

  final String dateKey; // YYYY-MM-DD
  final DateTime? checkInUtc;
  final DateTime? checkOutUtc;
  final SyncStatus syncStatus;
  final String statusLabel;
  final String? note;

  TodayAttendanceStatus get todayStatus {
    if (checkOutUtc != null) return TodayAttendanceStatus.checkedOut;
    if (checkInUtc != null) return TodayAttendanceStatus.checkedIn;
    return TodayAttendanceStatus.notCheckedIn;
  }

  Duration elapsedDuration(DateTime nowUtc) {
    if (checkInUtc == null) return Duration.zero;
    final end = checkOutUtc ?? nowUtc;
    final diff = end.difference(checkInUtc!);
    return diff.isNegative ? Duration.zero : diff;
  }

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      dateKey: json['date'] as String,
      checkInUtc: json['checkInTime'] != null
          ? DateTime.parse(json['checkInTime'] as String).toUtc()
          : null,
      checkOutUtc: json['checkOutTime'] != null
          ? DateTime.parse(json['checkOutTime'] as String).toUtc()
          : null,
      syncStatus: SyncStatus.fromWire(json['syncStatus'] as String? ?? 'SYNCED'),
      statusLabel: (json['status'] as String?) ?? 'Present',
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'date': dateKey,
    'checkInTime': checkInUtc?.toUtc().toIso8601String(),
    'checkOutTime': checkOutUtc?.toUtc().toIso8601String(),
    'syncStatus': syncStatus.wireValue,
    'status': statusLabel,
    if (note != null) 'note': note,
  };

  AttendanceRecord copyWith({
    DateTime? checkInUtc,
    DateTime? checkOutUtc,
    SyncStatus? syncStatus,
    String? statusLabel,
    String? note,
  }) {
    return AttendanceRecord(
      dateKey: dateKey,
      checkInUtc: checkInUtc ?? this.checkInUtc,
      checkOutUtc: checkOutUtc ?? this.checkOutUtc,
      syncStatus: syncStatus ?? this.syncStatus,
      statusLabel: statusLabel ?? this.statusLabel,
      note: note ?? this.note,
    );
  }
}
