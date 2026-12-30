import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/attendance_controller.dart';
import '../../controllers/leave_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/constants/mock_scenarios.dart';
import '../../services/location/location_service.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late TextEditingController _urlController;
  late TextEditingController _officeLatController;
  late TextEditingController _officeLngController;
  late TextEditingController _radiusController;
  late TextEditingController _simLatController;
  late TextEditingController _simLngController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsController>();
    _urlController = TextEditingController(text: settings.config.apiBaseUrl);
    _officeLatController = TextEditingController(
      text: settings.config.officeLatitude.toString(),
    );
    _officeLngController = TextEditingController(
      text: settings.config.officeLongitude.toString(),
    );
    _radiusController = TextEditingController(
      text: settings.config.geofenceRadiusMeters.toStringAsFixed(0),
    );
    _simLatController = TextEditingController(
      text: settings.customLatitude.toString(),
    );
    _simLngController = TextEditingController(
      text: settings.customLongitude.toString(),
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _officeLatController.dispose();
    _officeLngController.dispose();
    _radiusController.dispose();
    _simLatController.dispose();
    _simLngController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final attendance = context.read<AttendanceController>();
    final leave = context.read<LeaveController>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mock HTTP API',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Base URL',
                    hintText: 'http://10.0.2.2:8080',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton(
                      onPressed: () async {
                        await settings.setApiBaseUrl(_urlController.text);
                        if (!context.mounted) return;
                        await Future.wait([
                          attendance.refreshDashboard(),
                          leave.refresh(),
                        ]);
                      },
                      child: const Text('Save & Reload'),
                    ),
                    TextButton(
                      onPressed: () {
                        _urlController.text = 'http://10.0.2.2:8080';
                      },
                      child: const Text('Emulator Default'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mock API Scenario (Reviewer Lab)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<MockScenario>(
                  initialValue: settings.scenario,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Scenario'),
                  items: MockScenario.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) settings.setScenario(value);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  settings.scenario.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Location Simulation',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<SimulatedLocationMode>(
                  initialValue: settings.locationMode,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'GPS Source'),
                  items: SimulatedLocationMode.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) settings.setLocationMode(value);
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  settings.locationMode.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (settings.locationMode == SimulatedLocationMode.custom) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _simLatController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Sim Latitude',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _simLngController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Sim Longitude',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      final lat = double.tryParse(_simLatController.text);
                      final lng = double.tryParse(_simLngController.text);
                      if (lat != null && lng != null) {
                        settings.setCustomCoordinates(lat, lng);
                      }
                    },
                    child: const Text('Apply Simulated Coordinates'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Office Geofence Configuration',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _officeLatController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Latitude'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _officeLngController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Longitude',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _radiusController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Allowed Radius (metres)',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () {
                    final lat = double.tryParse(_officeLatController.text);
                    final lng = double.tryParse(_officeLngController.text);
                    final radius = double.tryParse(_radiusController.text);
                    if (lat != null && lng != null && radius != null) {
                      settings.setOfficeConfig(
                        latitude: lat,
                        longitude: lng,
                        radiusMeters: radius,
                      );
                    }
                  },
                  child: const Text('Save Office Config'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
