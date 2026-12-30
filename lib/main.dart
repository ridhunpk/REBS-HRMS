import 'package:flutter/material.dart';

import 'app.dart';
import 'controllers/attendance_controller.dart';
import 'controllers/leave_controller.dart';
import 'controllers/settings_controller.dart';
import 'services/api/api_client.dart';
import 'services/api/hrms_api_service.dart';
import 'services/connectivity/connectivity_service.dart';
import 'services/location/location_service.dart';
import 'services/storage/hive_storage.dart';
import 'services/sync/sync_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = HiveStorage();
  await storage.init();

  final settingsController = SettingsController(storage: storage);
  await settingsController.load();

  final apiClient = ApiClient(
    configProvider: () => settingsController.config,
    scenarioProvider: () => settingsController.scenario,
  );
  final apiService = DioHrmsApiService(apiClient);
  final connectivityService = DeviceConnectivityService();
  final locationService = DeviceLocationService(
    simulatedPointProvider: settingsController.currentSimulatedPoint,
  );
  final syncEngine = SyncEngine(
    apiService: apiService,
    storage: storage,
    connectivityService: connectivityService,
  );

  final attendanceController = AttendanceController(
    apiService: apiService,
    storage: storage,
    locationService: locationService,
    connectivityService: connectivityService,
    syncEngine: syncEngine,
    configProvider: () => settingsController.config,
  );

  final leaveController = LeaveController(
    apiService: apiService,
    storage: storage,
    connectivityService: connectivityService,
    companyTodayProvider: () => attendanceController.companyToday,
  );

  runApp(
    RebsHrmsApp(
      settingsController: settingsController,
      attendanceController: attendanceController,
      leaveController: leaveController,
    ),
  );

  // Hydrate cache immediately and fetch fresh server data asynchronously.
  attendanceController.initialize();
  leaveController.initialize();
}
