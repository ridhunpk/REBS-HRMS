import '../../core/errors/app_exception.dart';
import '../../models/attendance_record.dart';
import '../../models/sync_result.dart';
import '../api/hrms_api_service.dart';
import '../connectivity/connectivity_service.dart';
import '../storage/local_storage.dart';

/// Processes the persisted FIFO queue of pending attendance events.
///
/// Key reliability guarantees:
/// 1. Strict ordering: stops syncing a day's subsequent CHECK_OUT if its
///    preceding CHECK_IN has not succeeded yet (prevents out-of-order writes).
/// 2. Idempotency: sends the immutable client-generated UUIDv4 `eventId` on
///    every retry so timeouts after server acceptance never create duplicates.
/// 3. Conflict handling: HTTP 409/422 permanently marks an event `REJECTED` with
///    the server explanation instead of looping endlessly.
/// 4. Transient errors: timeouts / 5xx / network errors keep the event
///    `PENDING` with incremented retry count so it can safely retry later.
class SyncEngine {
  SyncEngine({
    required HrmsApiService apiService,
    required this._storage,
    required ConnectivityService connectivityService,
  }) : _api = apiService,
       _connectivity = connectivityService;

  final HrmsApiService _api;
  final LocalStorage _storage;
  final ConnectivityService _connectivity;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  Future<SyncResult> syncPendingEvents() async {
    if (_isSyncing) {
      return const SyncResult(message: 'Sync is already in progress.');
    }

    final online = await _connectivity.isOnline;
    if (!online) {
      return const SyncResult(skippedOffline: true);
    }

    _isSyncing = true;
    var synced = 0;
    var rejected = 0;
    var failed = 0;
    final blockedDates = <String>{};

    try {
      final pending = await _storage.getPendingEvents();
      for (final event in pending) {
        // Preserve check-in -> check-out ordering per day.
        if (blockedDates.contains(event.dateKey)) {
          failed++;
          continue;
        }

        try {
          final response = await _api.submitAttendanceEvent(event);
          final updated = event.copyWith(
            syncStatus: SyncStatus.synced,
            serverRecordId: response.recordId,
            syncedAtUtc: DateTime.now().toUtc(),
            clearError: true,
          );
          await _storage.updateEvent(updated);
          synced++;
        } on ConflictException catch (e) {
          final updated = event.copyWith(
            syncStatus: SyncStatus.rejected,
            errorMessage: e.message,
          );
          await _storage.updateEvent(updated);
          rejected++;
          // Do not automatically submit a dependent CHECK_OUT if CHECK_IN was rejected.
          if (event.type == AttendanceEventType.checkIn) {
            blockedDates.add(event.dateKey);
          }
        } on ValidationException catch (e) {
          final updated = event.copyWith(
            syncStatus: SyncStatus.rejected,
            errorMessage: e.message,
          );
          await _storage.updateEvent(updated);
          rejected++;
          if (event.type == AttendanceEventType.checkIn) {
            blockedDates.add(event.dateKey);
          }
        } on ApiTimeoutException catch (e) {
          // Critical: keep PENDING with the exact same `eventId`.
          // On the next retry the server deduplicates if it already accepted it.
          final updated = event.copyWith(
            syncStatus: SyncStatus.pending,
            retryCount: event.retryCount + 1,
            errorMessage: e.message,
          );
          await _storage.updateEvent(updated);
          failed++;
          blockedDates.add(event.dateKey);
        } on AppException catch (e) {
          final updated = event.copyWith(
            syncStatus: SyncStatus.pending,
            retryCount: event.retryCount + 1,
            errorMessage: e.message,
          );
          await _storage.updateEvent(updated);
          failed++;
          blockedDates.add(event.dateKey);
        }
      }

      if (synced > 0) {
        await _storage.setLastSyncedAt(DateTime.now().toUtc());
      }

      return SyncResult(
        syncedCount: synced,
        rejectedCount: rejected,
        failedCount: failed,
      );
    } finally {
      _isSyncing = false;
    }
  }
}
