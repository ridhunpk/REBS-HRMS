import 'package:geolocator/geolocator.dart';

import '../../core/errors/app_exception.dart';

class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.isSimulated = false,
  });

  final double latitude;
  final double longitude;
  final bool isSimulated;
}

enum SimulatedLocationMode {
  deviceGps('Device GPS', 'Use real device GPS hardware.'),
  atOffice('At Office (Inside 200m)', 'Simulated coordinates 25m from office.'),
  outsideOffice(
    'Outside Office (~650m)',
    'Simulated coordinates outside the 200m geofence.',
  ),
  custom('Custom Coordinates', 'Use reviewer-entered latitude & longitude.');

  const SimulatedLocationMode(this.label, this.description);
  final String label;
  final String description;
}

abstract class LocationService {
  Future<GeoPoint> getCurrentLocation();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

/// Real GPS implementation using `geolocator` with reviewer simulation hooks.
class DeviceLocationService implements LocationService {
  DeviceLocationService({
    required this._simulatedPointProvider,
  });

  final GeoPoint? Function() _simulatedPointProvider;

  @override
  Future<GeoPoint> getCurrentLocation() async {
    final simulated = _simulatedPointProvider();
    if (simulated != null) {
      return simulated;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        'Location services are disabled. Please turn on GPS or use Location Simulation in Settings.',
        kind: LocationErrorKind.serviceDisabled,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationException(
          'Location permission was denied. Grant permission to verify you are within the office geofence.',
          kind: LocationErrorKind.permissionDenied,
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is permanently denied. Enable it from Android App Settings or use Location Simulation.',
        kind: LocationErrorKind.permissionDeniedForever,
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      throw const LocationException(
        'Current location is temporarily unavailable. Retry outdoors or enable Location Simulation in Settings.',
        kind: LocationErrorKind.unavailable,
      );
    }
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
