import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rebs_hrms/controllers/attendance_controller.dart';
import 'package:rebs_hrms/controllers/leave_controller.dart';
import 'package:rebs_hrms/core/config/app_config.dart';
import 'package:rebs_hrms/models/attendance_record.dart';
import 'package:rebs_hrms/models/employee.dart';
import 'package:rebs_hrms/services/location/location_service.dart';
import 'package:rebs_hrms/services/sync/sync_engine.dart';
import 'package:rebs_hrms/views/dashboard/dashboard_view.dart';

import 'attendance_rules_test.dart';

class _StubLocationService implements LocationService {
  @override
  Future<GeoPoint> getCurrentLocation() async => const GeoPoint(
    latitude: 12.9716,
    longitude: 77.5946,
    isSimulated: true,
  );

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

void main() {
  testWidgets('Dashboard shows Pending Sync badge and offline banner', (
    tester,
  ) async {
    final storage = FakeLocalStorage();
    await storage.saveEmployee(
      const Employee(
        id: 'EMP-1042',
        name: 'Aarav Nair',
        department: 'Engineering',
        role: 'Flutter Developer',
        office: OfficeConfig(
          name: 'REBS HQ',
          latitude: 12.9716,
          longitude: 77.5946,
          radiusMeters: 200,
          timezoneName: 'IST (UTC+05:30)',
          timezoneOffsetMinutes: 330,
        ),
      ),
    );
    await storage.enqueueEvent(
      AttendanceEvent(
        eventId: 'evt-pending-ui',
        employeeId: 'EMP-1042',
        dateKey: '2026-12-30',
        type: AttendanceEventType.checkIn,
        timestampUtc: DateTime.utc(2026, 12, 30, 4, 0),
        latitude: 12.9716,
        longitude: 77.5946,
        syncStatus: SyncStatus.pending,
      ),
    );

    final connectivity = FakeConnectivity(online: false);
    final api = FakeIdempotentApi();
    final syncEngine = SyncEngine(
      apiService: api,
      storage: storage,
      connectivityService: connectivity,
    );

    final attendanceController = AttendanceController(
      apiService: api,
      storage: storage,
      locationService: _StubLocationService(),
      connectivityService: connectivity,
      syncEngine: syncEngine,
      configProvider: () => const AppConfig(),
      clock: () => DateTime.utc(2026, 12, 30, 6, 0),
    );
    final leaveController = LeaveController(
      apiService: api,
      storage: storage,
      connectivityService: connectivity,
      companyTodayProvider: () => DateTime(2026, 12, 30),
    );

    await attendanceController.initialize();
    await leaveController.initialize();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: attendanceController),
          ChangeNotifierProvider.value(value: leaveController),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DashboardView()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Aarav Nair'), findsOneWidget);
    expect(find.text('Pending Sync'), findsWidgets);
    expect(find.textContaining('Offline mode'), findsOneWidget);
    expect(find.textContaining('Sync Now'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    attendanceController.dispose();
    leaveController.dispose();
  });
}
