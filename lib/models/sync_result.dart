class SyncResult {
  const SyncResult({
    this.syncedCount = 0,
    this.rejectedCount = 0,
    this.failedCount = 0,
    this.skippedOffline = false,
    this.message,
  });

  final int syncedCount;
  final int rejectedCount;
  final int failedCount;
  final bool skippedOffline;
  final String? message;

  bool get hadChanges => syncedCount > 0 || rejectedCount > 0;
  bool get hasFailures => failedCount > 0;

  String get summary {
    if (message != null && message!.isNotEmpty) return message!;
    if (skippedOffline) return 'Offline: pending events kept safely on device.';
    if (syncedCount == 0 && rejectedCount == 0 && failedCount == 0) {
      return 'All attendance events are up to date.';
    }
    final parts = <String>[];
    if (syncedCount > 0) parts.add('$syncedCount synced');
    if (rejectedCount > 0) parts.add('$rejectedCount rejected');
    if (failedCount > 0) parts.add('$failedCount awaiting retry');
    return 'Sync complete: ${parts.join(', ')}.';
  }
}
