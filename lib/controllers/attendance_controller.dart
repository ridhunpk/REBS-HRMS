import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../core/errors/app_exception.dart';
import '../core/utils/date_time_utils.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../models/sync_result.dart';
import '../services/api/hrms_api_service.dart';
import '../services/connectivity/connectivity_service.dart';
import '../services/location/location_service.dart';
import '../services/storage/local_storage.dart';
import '../services/sync/sync_engine.dart';
import '../services/validation/attendance_validator.dart';

/// MVC Controller for employee profile, dashboard attendance state,
/// offline-first event capture, and ordered synchronization.
class AttendanceController extends ChangeNotifier {
  AttendanceController({
    required HrmsApiService apiService,
    required this._storage,
    required LocationService locationService,
    required ConnectivityService connectivityService,
    required this._syncEngine,
    required this._configProvider,
    DateTime Function()? clock,
  }) : _api = apiService,
       _location = locationService,
       _connectivity = connectivityService,
       _clock = clock ?? DateTime.now;

  final HrmsApiService _api;
  final LocalStorage _storage;
  final LocationService _location;
  final ConnectivityService _connectivity;
  final SyncEngine _syncEngine;
  final AppConfig Function() _configProvider;
  final DateTime Function() _clock;

  StreamSubscription<bool>? _connectivitySub;
  Timer? _elapsedTimer;

  Employee? _employee;
  List<AttendanceRecord> _serverRecords = [];
  List<AttendanceEvent> _events = [];
  DateTime? _lastSyncedAtUtc;

  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isSyncing = false;
  bool _isOnline = true;
  String? _errorMessage;
  LocationErrorKind? _lastLocationErrorKind;
  String? _statusMessage;
  bool _actionLock = false;

  Employee? get employee => _employee;
  List<AttendanceEvent> get events => List.unmodifiable(_events);
  DateTime? get lastSyncedAtUtc => _lastSyncedAtUtc;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  String? get errorMessage => _errorMessage;
  LocationErrorKind? get lastLocationErrorKind => _lastLocationErrorKind;
  String? get statusMessage => _statusMessage;

  int get pendingCount =>
      _events.where((e) => e.syncStatus == SyncStatus.pending).length;
  int get rejectedCount =>
      _events.where((e) => e.syncStatus == SyncStatus.rejected).length;

  /// Effective office configuration combining API profile with local overrides.
  OfficeConfig get effectiveOffice {
    final cfg = _configProvider();
    final base = _employee?.office;
    return OfficeConfig(
      name: base?.name ?? 'REBS HQ',
      latitude: cfg.officeLatitude,
      longitude: cfg.officeLongitude,
      radiusMeters: cfg.geofenceRadiusMeters,
      timezoneName: base?.timezoneName ?? cfg.companyTimezoneName,
      timezoneOffsetMinutes:
          base?.timezoneOffsetMinutes ?? cfg.companyTimezoneOffset.inMinutes,
    );
  }

  String get todayDateKey => DateTimeUtils.companyDateKey(
    _clock(),
    effectiveOffice.timezoneOffset,
  );

  DateTime get companyToday => DateTimeUtils.dateOnly(
    DateTimeUtils.toCompanyDateTime(_clock(), effectiveOffice.timezoneOffset),
  );

  /// Merges server-fetched records with local pending/rejected events so the UI
  /// always reflects offline actions immediately.
  List<AttendanceRecord> get mergedRecords {
    final byDate = <String, AttendanceRecord>{
      for (final record in _serverRecords) record.dateKey: record,
    };

    for (final event in _events) {
      final existing =
          byDate[event.dateKey] ??
          AttendanceRecord(
            dateKey: event.dateKey,
            syncStatus: event.syncStatus,
          );

      // Rejected events should not falsely mark the day as checked in/out
      // unless there is already a synced check-in/out on the server.
      if (event.syncStatus == SyncStatus.rejected) {
        byDate[event.dateKey] = existing.copyWith(
          syncStatus: existing.syncStatus == SyncStatus.pending
              ? SyncStatus.pending
              : SyncStatus.rejected,
          note: event.errorMessage,
        );
        continue;
      }

      DateTime? checkIn = existing.checkInUtc;
      DateTime? checkOut = existing.checkOutUtc;
      if (event.type == AttendanceEventType.checkIn) {
        checkIn ??= event.timestampUtc;
      } else {
        checkOut = event.timestampUtc;
      }

      final nextStatus =
          (event.syncStatus == SyncStatus.pending ||
                  existing.syncStatus == SyncStatus.pending)
              ? SyncStatus.pending
              : SyncStatus.synced;

      byDate[event.dateKey] = existing.copyWith(
        checkInUtc: checkIn,
        checkOutUtc: checkOut,
        syncStatus: nextStatus,
        statusLabel: checkOut != null ? 'Present' : 'In Progress',
      );
    }

    final sorted = byDate.values.toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return sorted;
  }

  List<AttendanceRecord> get latestFiveRecords =>
      mergedRecords.take(5).toList();

  AttendanceRecord? get todayRecord {
    final key = todayDateKey;
    for (final record in mergedRecords) {
      if (record.dateKey == key) return record;
    }
    return null;
  }

  TodayAttendanceStatus get todayStatus =>
      todayRecord?.todayStatus ?? TodayAttendanceStatus.notCheckedIn;

  Duration get elapsedWorkingDuration =>
      todayRecord?.elapsedDuration(_clock().toUtc()) ?? Duration.zero;

  Future<void> initialize() async {
    _isOnline = await _connectivity.isOnline;
    _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onConnectivityChanged.listen((online) {
      final wasOffline = !_isOnline;
      _isOnline = online;
      notifyListeners();
      if (online && wasOffline) {
        // Automatically attempt sync when connectivity returns.
        syncNow(isAuto: true);
      }
    });

    await _hydrateFromCache();
    _ensureElapsedTimer();
    await refreshDashboard(silentIfCached: true);
  }

  Future<void> _hydrateFromCache() async {
    _employee = await _storage.getEmployee();
    _serverRecords = await _storage.getAttendanceRecords();
    _events = await _storage.getAllEvents();
    _lastSyncedAtUtc = await _storage.getLastSyncedAt();
    notifyListeners();
  }

  Future<void> refreshDashboard({bool silentIfCached = false}) async {
    if (!silentIfCached || _employee == null) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    final online = await _connectivity.isOnline;
    _isOnline = online;
    if (!online) {
      _isLoading = false;
      _errorMessage = _employee == null
          ? 'You are offline and no cached data is available yet.'
          : null;
      notifyListeners();
      return;
    }

    try {
      final monthKey = DateTimeUtils.companyMonthKey(
        _clock(),
        effectiveOffice.timezoneOffset,
      );
      final employee = await _api.fetchEmployee();
      final records = await _api.fetchAttendance(monthKey);

      _employee = employee;
      _serverRecords = records;
      _errorMessage = null;
      _lastSyncedAtUtc = _clock().toUtc();

      await _storage.saveEmployee(employee);
      await _storage.saveAttendanceRecords(records);
      await _storage.setLastSyncedAt(_lastSyncedAtUtc!);
      _events = await _storage.getAllEvents();
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      _ensureElapsedTimer();
      notifyListeners();
    }
  }

  Future<void> checkIn() => _captureEvent(AttendanceEventType.checkIn);

  Future<void> checkOut() => _captureEvent(AttendanceEventType.checkOut);

  Future<void> _captureEvent(AttendanceEventType type) async {
    // Guard against rapid repeated taps creating duplicate events.
    if (_actionLock || _isSubmitting) return;
    _actionLock = true;
    _isSubmitting = true;
    _errorMessage = null;
    _lastLocationErrorKind = null;
    _statusMessage = null;
    notifyListeners();

    try {
      final transitionError = AttendanceValidator.validateTransition(
        currentStatus: todayStatus,
        type: type,
      );
      if (transitionError != null) {
        _errorMessage = transitionError;
        return;
      }

      final point = await _location.getCurrentLocation();
      final distance = AttendanceValidator.validateGeofence(
        location: point,
        office: effectiveOffice,
      );

      final nowUtc = _clock().toUtc();
      final dateKey = DateTimeUtils.companyDateKey(
        nowUtc,
        effectiveOffice.timezoneOffset,
      );

      final event = AttendanceEvent(
        eventId: DateTimeUtils.generateUuidV4(),
        employeeId: _employee?.id ?? _configProvider().employeeId,
        dateKey: dateKey,
        type: type,
        timestampUtc: nowUtc,
        latitude: point.latitude,
        longitude: point.longitude,
        syncStatus: SyncStatus.pending,
        createdAtUtc: nowUtc,
      );

      final saved = await _storage.enqueueEvent(event);
      _events = [..._events, saved];
      _ensureElapsedTimer();
      notifyListeners();

      final simulatedTag = point.isSimulated ? ' (simulated GPS)' : '';
      final online = await _connectivity.isOnline;
      _isOnline = online;

      if (!online) {
        _statusMessage =
            '${type.label} saved offline at ${distance.toStringAsFixed(0)}m from office$simulatedTag. '
            'Marked Pending Sync.';
        return;
      }

      await syncNow(isAuto: true);
    } on LocationException catch (e) {
      _errorMessage = e.message;
      _lastLocationErrorKind = e.kind;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isSubmitting = false;
      _actionLock = false;
      notifyListeners();
    }
  }

  Future<SyncResult> syncNow({bool isAuto = false}) async {
    if (_isSyncing) {
      return const SyncResult(message: 'Sync already running.');
    }

    _isSyncing = true;
    if (!isAuto) {
      _statusMessage = null;
      _errorMessage = null;
    }
    notifyListeners();

    try {
      final result = await _syncEngine.syncPendingEvents();
      _events = await _storage.getAllEvents();
      _lastSyncedAtUtc = await _storage.getLastSyncedAt();
      _statusMessage = result.summary;

      if (result.syncedCount > 0 && await _connectivity.isOnline) {
        await refreshDashboard(silentIfCached: true);
      }
      return result;
    } finally {
      _isSyncing = false;
      _ensureElapsedTimer();
      notifyListeners();
    }
  }

  Future<bool> openLocationSettings() => _location.openLocationSettings();

  Future<bool> openAppSettings() => _location.openAppSettings();

  void clearMessages() {
    _errorMessage = null;
    _statusMessage = null;
    _lastLocationErrorKind = null;
    notifyListeners();
  }

  void _ensureElapsedTimer() {
    if (todayStatus == TodayAttendanceStatus.checkedIn) {
      _elapsedTimer ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => notifyListeners(),
      );
    } else {
      _elapsedTimer?.cancel();
      _elapsedTimer = null;
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _elapsedTimer?.cancel();
    super.dispose();
  }
}
