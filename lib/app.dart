import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/attendance_controller.dart';
import 'controllers/leave_controller.dart';
import 'controllers/settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'views/splash/splash_view.dart';

class RebsHrmsApp extends StatelessWidget {
  const RebsHrmsApp({
    super.key,
    required this.settingsController,
    required this.attendanceController,
    required this.leaveController,
  });

  final SettingsController settingsController;
  final AttendanceController attendanceController;
  final LeaveController leaveController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsController),
        ChangeNotifierProvider.value(value: attendanceController),
        ChangeNotifierProvider.value(value: leaveController),
      ],
      child: MaterialApp(
        title: 'REBS HRMS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const SplashView(),
      ),
    );
  }
}
