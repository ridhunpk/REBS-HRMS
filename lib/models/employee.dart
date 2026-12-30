class OfficeConfig {
  const OfficeConfig({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.timezoneName,
    required this.timezoneOffsetMinutes,
  });

  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final String timezoneName;
  final int timezoneOffsetMinutes;

  Duration get timezoneOffset => Duration(minutes: timezoneOffsetMinutes);

  factory OfficeConfig.fromJson(Map<String, dynamic> json) {
    return OfficeConfig(
      name: (json['name'] as String?) ?? 'REBS HQ',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 12.9716,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 77.5946,
      radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 200.0,
      timezoneName: (json['timezoneName'] as String?) ?? 'IST (UTC+05:30)',
      timezoneOffsetMinutes:
          (json['timezoneOffsetMinutes'] as num?)?.toInt() ?? 330,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'radiusMeters': radiusMeters,
    'timezoneName': timezoneName,
    'timezoneOffsetMinutes': timezoneOffsetMinutes,
  };

  OfficeConfig copyWith({
    String? name,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    String? timezoneName,
    int? timezoneOffsetMinutes,
  }) {
    return OfficeConfig(
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      timezoneName: timezoneName ?? this.timezoneName,
      timezoneOffsetMinutes:
          timezoneOffsetMinutes ?? this.timezoneOffsetMinutes,
    );
  }
}

class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.department,
    required this.role,
    required this.office,
  });

  final String id;
  final String name;
  final String department;
  final String role;
  final OfficeConfig office;

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: (json['id'] as String?) ?? 'EMP-1042',
      name: (json['name'] as String?) ?? 'Aarav Nair',
      department: (json['department'] as String?) ?? 'Engineering',
      role: (json['role'] as String?) ?? 'Mobile Developer',
      office: OfficeConfig.fromJson(
        (json['office'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'department': department,
    'role': role,
    'office': office.toJson(),
  };

  Employee copyWith({
    String? id,
    String? name,
    String? department,
    String? role,
    OfficeConfig? office,
  }) {
    return Employee(
      id: id ?? this.id,
      name: name ?? this.name,
      department: department ?? this.department,
      role: role ?? this.role,
      office: office ?? this.office,
    );
  }
}
