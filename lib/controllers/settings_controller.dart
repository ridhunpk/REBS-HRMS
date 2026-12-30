import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../core/constants/mock_scenarios.dart';
import '../services/location/location_service.dart';
import '../services/storage/local_storage.dart';

/// Controller managing configurable environment settings and reviewer test hooks
/// (mock API URL, active HTTP scenario, office coordinates, GPS simulation).
class SettingsController extends ChangeNotifier {
  SettingsController({
    required this._storage,
    AppConfig initialConfig = const AppConfig(),
  }) : _config = initialConfig;

  final LocalStorage _storage;

  AppConfig _config;
  MockScenario _scenario = MockScenario.success;
  SimulatedLocationMode _locationMode = SimulatedLocationMode.atOffice;
  double _customLatitude = AppConfig.defaultOfficeLatitude;
  double _customLongitude = AppConfig.defaultOfficeLongitude;
  bool _initialized = false;

  AppConfig get config => _config;
  MockScenario get scenario => _scenario;
  SimulatedLocationMode get locationMode => _locationMode;
  double get customLatitude => _customLatitude;
  double get customLongitude => _customLongitude;
  bool get initialized => _initialized;

  Future<void> load() async {
    final savedUrl = await _storage.getMeta('settings_api_base_url');
    final savedScenario = await _storage.getMeta('settings_mock_scenario');
    final savedLocationMode = await _storage.getMeta('settings_location_mode');
    final savedLat = double.tryParse(
      (await _storage.getMeta('settings_office_lat')) ?? '',
    );
    final savedLng = double.tryParse(
      (await _storage.getMeta('settings_office_lng')) ?? '',
    );
    final savedRadius = double.tryParse(
      (await _storage.getMeta('settings_geofence_radius')) ?? '',
    );

    _config = _config.copyWith(
      apiBaseUrl: (savedUrl != null && savedUrl.isNotEmpty) ? savedUrl : null,
      officeLatitude: savedLat,
      officeLongitude: savedLng,
      geofenceRadiusMeters: savedRadius,
    );
    _scenario = MockScenario.fromId(savedScenario);
    if (savedLocationMode != null) {
      _locationMode = SimulatedLocationMode.values.firstWhere(
        (m) => m.name == savedLocationMode,
        orElse: () => SimulatedLocationMode.atOffice,
      );
    }
    _customLatitude = _config.officeLatitude;
    _customLongitude = _config.officeLongitude;
    _initialized = true;
    notifyListeners();
  }

  /// Returns a simulated [GeoPoint] when reviewer simulation is active,
  /// or `null` when real device GPS should be queried.
  GeoPoint? currentSimulatedPoint() {
    switch (_locationMode) {
      case SimulatedLocationMode.deviceGps:
        return null;
      case SimulatedLocationMode.atOffice:
        // ~25m north of configured office coordinates.
        return GeoPoint(
          latitude: _config.officeLatitude + 0.00022,
          longitude: _config.officeLongitude + 0.00005,
          isSimulated: true,
        );
      case SimulatedLocationMode.outsideOffice:
        // ~650m northeast of configured office coordinates.
        return GeoPoint(
          latitude: _config.officeLatitude + 0.0045,
          longitude: _config.officeLongitude + 0.0040,
          isSimulated: true,
        );
      case SimulatedLocationMode.custom:
        return GeoPoint(
          latitude: _customLatitude,
          longitude: _customLongitude,
          isSimulated: true,
        );
    }
  }

  Future<void> setApiBaseUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    _config = _config.copyWith(apiBaseUrl: trimmed);
    await _storage.setMeta('settings_api_base_url', trimmed);
    notifyListeners();
  }

  Future<void> setScenario(MockScenario scenario) async {
    _scenario = scenario;
    await _storage.setMeta('settings_mock_scenario', scenario.id);
    notifyListeners();
  }

  Future<void> setLocationMode(SimulatedLocationMode mode) async {
    _locationMode = mode;
    await _storage.setMeta('settings_location_mode', mode.name);
    notifyListeners();
  }

  Future<void> setCustomCoordinates(double lat, double lng) async {
    _customLatitude = lat;
    _customLongitude = lng;
    notifyListeners();
  }

  Future<void> setOfficeConfig({
    required double latitude,
    required double longitude,
    required double radiusMeters,
  }) async {
    _config = _config.copyWith(
      officeLatitude: latitude,
      officeLongitude: longitude,
      geofenceRadiusMeters: radiusMeters,
    );
    await _storage.setMeta('settings_office_lat', latitude.toString());
    await _storage.setMeta('settings_office_lng', longitude.toString());
    await _storage.setMeta('settings_geofence_radius', radiusMeters.toString());
    notifyListeners();
  }
}
