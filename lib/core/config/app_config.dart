/// Application-wide configuration defaults.
///
/// Office coordinates, geofence radius, timezone offset, and API base URL are
/// kept configurable so reviewers can test different environments without
/// rebuilding the app.
class AppConfig {
  const AppConfig({
    this.apiBaseUrl = defaultApiBaseUrl,
    this.officeLatitude = defaultOfficeLatitude,
    this.officeLongitude = defaultOfficeLongitude,
    this.geofenceRadiusMeters = defaultGeofenceRadiusMeters,
    this.companyTimezoneName = defaultTimezoneName,
    this.companyTimezoneOffset = defaultTimezoneOffset,
    this.requestTimeout = const Duration(seconds: 6),
    this.employeeId = defaultEmployeeId,
  });

  /// Default base URL for Android emulator reaching host machine localhost.
  static const String defaultApiBaseUrl = 'http://10.0.2.2:8080';

  /// Default REBS office coordinates (Bengaluru tech park example).
  static const double defaultOfficeLatitude = 12.9716;
  static const double defaultOfficeLongitude = 77.5946;
  static const double defaultGeofenceRadiusMeters = 200.0;

  static const String defaultTimezoneName = 'IST (UTC+05:30)';
  static const Duration defaultTimezoneOffset = Duration(
    hours: 5,
    minutes: 30,
  );
  static const String defaultEmployeeId = 'EMP-1042';

  final String apiBaseUrl;
  final double officeLatitude;
  final double officeLongitude;
  final double geofenceRadiusMeters;
  final String companyTimezoneName;
  final Duration companyTimezoneOffset;
  final Duration requestTimeout;
  final String employeeId;

  AppConfig copyWith({
    String? apiBaseUrl,
    double? officeLatitude,
    double? officeLongitude,
    double? geofenceRadiusMeters,
    String? companyTimezoneName,
    Duration? companyTimezoneOffset,
    Duration? requestTimeout,
    String? employeeId,
  }) {
    return AppConfig(
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      officeLatitude: officeLatitude ?? this.officeLatitude,
      officeLongitude: officeLongitude ?? this.officeLongitude,
      geofenceRadiusMeters: geofenceRadiusMeters ?? this.geofenceRadiusMeters,
      companyTimezoneName: companyTimezoneName ?? this.companyTimezoneName,
      companyTimezoneOffset:
          companyTimezoneOffset ?? this.companyTimezoneOffset,
      requestTimeout: requestTimeout ?? this.requestTimeout,
      employeeId: employeeId ?? this.employeeId,
    );
  }
}
