import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Local standalone Mock HTTP API for REBS HRMS.
///
/// Run with:
///   dart run mock_api/server.dart
///
/// Optional env vars:
///   PORT=8080
///   DEFAULT_SCENARIO=success
///
/// Supported `X-Mock-Scenario` header values:
/// - success (default)
/// - slow
/// - timeout_after_accept
/// - server_error
/// - duplicate_attendance
/// - leave_rejected
class MockHrmsState {
  MockHrmsState() {
    reset();
  }

  static const String employeeId = 'EMP-1042';
  static const double officeLat = 12.9716;
  static const double officeLng = 77.5946;
  static const double geofenceRadiusMeters = 200.0;
  static const int timezoneOffsetMinutes = 330; // IST +05:30

  late Map<String, dynamic> employee;
  late Map<String, Map<String, dynamic>> attendanceByDate;
  late Map<String, Map<String, dynamic>> processedEventsById;
  late int casualBalance;
  late int sickBalance;
  late int totalAllocated;
  late List<Map<String, dynamic>> leaveRequests;
  int _recordSeq = 1;

  void reset() {
    employee = {
      'id': employeeId,
      'name': 'Aarav Nair',
      'department': 'Engineering',
      'role': 'Flutter Developer',
      'office': {
        'name': 'REBS HQ, Bengaluru',
        'latitude': officeLat,
        'longitude': officeLng,
        'radiusMeters': geofenceRadiusMeters,
        'timezoneName': 'IST (UTC+05:30)',
        'timezoneOffsetMinutes': timezoneOffsetMinutes,
      },
    };

    processedEventsById = {};
    attendanceByDate = {};
    final nowCompany = DateTime.now().toUtc().add(
      const Duration(minutes: timezoneOffsetMinutes),
    );

    // Seed 6 prior weekdays of attendance history.
    for (var i = 1; i <= 6; i++) {
      final d = nowCompany.subtract(Duration(days: i));
      final dateKey = _dateKey(d);
      final inTime = DateTime.utc(d.year, d.month, d.day, 3, 45); // 09:15 IST
      final outTime = DateTime.utc(d.year, d.month, d.day, 12, 50); // 18:20 IST
      attendanceByDate[dateKey] = {
        'date': dateKey,
        'checkInTime': inTime.toIso8601String(),
        'checkOutTime': outTime.toIso8601String(),
        'syncStatus': 'SYNCED',
        'status': 'Present',
      };
    }

    casualBalance = 8;
    sickBalance = 6;
    totalAllocated = 14;

    final nextWeek = nowCompany.add(const Duration(days: 7));
    final prevWeek = nowCompany.subtract(const Duration(days: 10));
    leaveRequests = [
      {
        'id': 'LV-1003',
        'type': 'CASUAL',
        'startDate': _dateKey(nextWeek),
        'endDate': _dateKey(nextWeek.add(const Duration(days: 1))),
        'days': 2,
        'reason': 'Attending a family function in Kochi.',
        'status': 'PENDING',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      },
      {
        'id': 'LV-1002',
        'type': 'SICK',
        'startDate': _dateKey(prevWeek),
        'endDate': _dateKey(prevWeek),
        'days': 1,
        'reason': 'Fever and rest advised by clinic doctor.',
        'status': 'APPROVED',
        'createdAt': DateTime.now()
            .toUtc()
            .subtract(const Duration(days: 12))
            .toIso8601String(),
      },
      {
        'id': 'LV-1001',
        'type': 'CASUAL',
        'startDate': _dateKey(prevWeek.subtract(const Duration(days: 8))),
        'endDate': _dateKey(prevWeek.subtract(const Duration(days: 7))),
        'days': 2,
        'reason': 'Personal travel plan over the weekend.',
        'status': 'REJECTED',
        'createdAt': DateTime.now()
            .toUtc()
            .subtract(const Duration(days: 20))
            .toIso8601String(),
        'serverMessage': 'Release freeze window — please reschedule.',
      },
    ];
  }

  String nextRecordId(String prefix) => '$prefix-${_recordSeq++}';

  static String _dateKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }
}

double _distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  final dLat = (lat2 - lat1) * pi / 180.0;
  final dLng = (lng2 - lng1) * pi / 180.0;
  final a =
      sin(dLat / 2) * sin(dLat / 2) +
      cos(lat1 * pi / 180.0) *
          cos(lat2 * pi / 180.0) *
          sin(dLng / 2) *
          sin(dLng / 2);
  return r * 2 * atan2(sqrt(a), sqrt(1 - a));
}

Future<void> _sendJson(
  HttpResponse response,
  int statusCode,
  Map<String, dynamic> body,
) async {
  response.statusCode = statusCode;
  response.headers.contentType = ContentType.json;
  response.headers.set('Access-Control-Allow-Origin', '*');
  response.headers.set('Access-Control-Allow-Headers', '*');
  response.headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  response.write(jsonEncode(body));
  await response.close();
}

Future<Map<String, dynamic>> _readJsonBody(HttpRequest request) async {
  final raw = await utf8.decoder.bind(request).join();
  if (raw.isEmpty) return {};
  final decoded = jsonDecode(raw);
  return decoded is Map<String, dynamic> ? decoded : {};
}

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final defaultScenario =
      Platform.environment['DEFAULT_SCENARIO'] ?? 'success';
  final state = MockHrmsState();

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln(
    'REBS HRMS Mock API listening on http://0.0.0.0:$port (default scenario: $defaultScenario)',
  );

  await for (final request in server) {
    if (request.method == 'OPTIONS') {
      await _sendJson(request.response, 204, {});
      continue;
    }

    final scenario =
        request.headers.value('X-Mock-Scenario') ?? defaultScenario;
    final path = request.uri.path;
    stdout.writeln(
      '[${DateTime.now().toIso8601String()}] ${request.method} $path (scenario=$scenario)',
    );

    if (scenario == 'slow') {
      await Future<void>.delayed(const Duration(milliseconds: 2500));
    }

    if (scenario == 'server_error' && path != '/health' && path != '/mock/reset') {
      await _sendJson(request.response, 500, {
        'code': 'SERVER_ERROR',
        'message': 'Simulated server error (500). Please retry later.',
      });
      continue;
    }

    try {
      if (request.method == 'GET' && path == '/health') {
        await _sendJson(request.response, 200, {'status': 'ok'});
      } else if (request.method == 'POST' && path == '/mock/reset') {
        state.reset();
        await _sendJson(request.response, 200, {
          'message': 'Mock server state reset.',
        });
      } else if (request.method == 'GET' && path == '/employee/me') {
        await _sendJson(request.response, 200, state.employee);
      } else if (request.method == 'GET' && path == '/attendance') {
        final month = request.uri.queryParameters['month'];
        final records = state.attendanceByDate.values
            .where((r) => month == null || (r['date'] as String).startsWith(month))
            .toList()
          ..sort(
            (a, b) => (b['date'] as String).compareTo(a['date'] as String),
          );
        await _sendJson(request.response, 200, {'records': records});
      } else if (request.method == 'POST' && path == '/attendance/events') {
        await _handleAttendanceEvent(request, state, scenario);
      } else if (request.method == 'GET' && path == '/leave/balance') {
        await _sendJson(request.response, 200, {
          'casual': state.casualBalance,
          'sick': state.sickBalance,
          'totalAllocated': state.totalAllocated,
        });
      } else if (request.method == 'GET' && path == '/leave/requests') {
        await _sendJson(request.response, 200, {
          'requests': state.leaveRequests,
        });
      } else if (request.method == 'POST' && path == '/leave/requests') {
        await _handleLeaveRequest(request, state, scenario);
      } else {
        await _sendJson(request.response, 404, {
          'code': 'NOT_FOUND',
          'message': 'Endpoint not found: ${request.method} $path',
        });
      }
    } catch (e) {
      await _sendJson(request.response, 500, {
        'code': 'INTERNAL_ERROR',
        'message': e.toString(),
      });
    }
  }
}

Future<void> _handleAttendanceEvent(
  HttpRequest request,
  MockHrmsState state,
  String scenario,
) async {
  final body = await _readJsonBody(request);
  final eventId =
      request.headers.value('Idempotency-Key') ?? (body['eventId'] as String?);
  final dateKey = body['date'] as String?;
  final type = body['type'] as String?;
  final timestamp = body['timestamp'] as String?;
  final location = body['location'] as Map<String, dynamic>?;

  if (eventId == null ||
      dateKey == null ||
      type == null ||
      timestamp == null ||
      location == null) {
    await _sendJson(request.response, 422, {
      'code': 'VALIDATION_ERROR',
      'message': 'Missing required attendance event fields.',
    });
    return;
  }

  // Idempotency check FIRST so retries after timeout return the original result.
  final existingEvent = state.processedEventsById[eventId];
  if (existingEvent != null) {
    await _sendJson(request.response, 200, {
      ...existingEvent,
      'deduplicated': true,
      'message': 'Event already processed (idempotent retry).',
    });
    return;
  }

  if (scenario == 'duplicate_attendance') {
    await _sendJson(request.response, 409, {
      'code': 'DUPLICATE_ATTENDANCE',
      'message':
          'Attendance already exists for $dateKey ($type). Rejected by server.',
    });
    return;
  }

  // Server-side geofence validation.
  final lat = (location['latitude'] as num?)?.toDouble();
  final lng = (location['longitude'] as num?)?.toDouble();
  if (lat == null || lng == null) {
    await _sendJson(request.response, 422, {
      'code': 'INVALID_LOCATION',
      'message': 'Valid latitude and longitude are required.',
    });
    return;
  }
  final dist = _distanceMeters(
    lat,
    lng,
    MockHrmsState.officeLat,
    MockHrmsState.officeLng,
  );
  if (dist > MockHrmsState.geofenceRadiusMeters) {
    await _sendJson(request.response, 422, {
      'code': 'OUTSIDE_GEOFENCE',
      'message':
          'Server rejected event: ${dist.toStringAsFixed(0)}m from office (limit ${MockHrmsState.geofenceRadiusMeters.toStringAsFixed(0)}m).',
    });
    return;
  }

  final record = state.attendanceByDate[dateKey];
  if (type == 'CHECK_IN') {
    if (record != null && record['checkInTime'] != null) {
      await _sendJson(request.response, 409, {
        'code': 'ALREADY_CHECKED_IN',
        'message': 'Server rejected check-in: already checked in on $dateKey.',
      });
      return;
    }
    state.attendanceByDate[dateKey] = {
      'date': dateKey,
      'checkInTime': timestamp,
      'checkOutTime': null,
      'syncStatus': 'SYNCED',
      'status': 'In Progress',
    };
  } else if (type == 'CHECK_OUT') {
    if (record == null || record['checkInTime'] == null) {
      await _sendJson(request.response, 409, {
        'code': 'CHECK_IN_REQUIRED',
        'message': 'Server rejected check-out: no check-in exists for $dateKey.',
      });
      return;
    }
    if (record['checkOutTime'] != null) {
      await _sendJson(request.response, 409, {
        'code': 'ALREADY_CHECKED_OUT',
        'message': 'Server rejected check-out: already checked out on $dateKey.',
      });
      return;
    }
    record['checkOutTime'] = timestamp;
    record['status'] = 'Present';
  } else {
    await _sendJson(request.response, 422, {
      'code': 'INVALID_EVENT_TYPE',
      'message': 'Unsupported event type: $type',
    });
    return;
  }

  final result = {
    'recordId': state.nextRecordId('ATT'),
    'eventId': eventId,
    'date': dateKey,
    'type': type,
    'deduplicated': false,
    'message': 'Attendance $type recorded.',
  };
  state.processedEventsById[eventId] = result;

  // Simulate timeout AFTER committing the event on the server!
  if (scenario == 'timeout_after_accept') {
    await Future<void>.delayed(const Duration(seconds: 9));
  }

  await _sendJson(request.response, 201, result);
}

Future<void> _handleLeaveRequest(
  HttpRequest request,
  MockHrmsState state,
  String scenario,
) async {
  final body = await _readJsonBody(request);
  if (scenario == 'leave_rejected') {
    await _sendJson(request.response, 422, {
      'code': 'SERVER_POLICY_VIOLATION',
      'message':
          'Server rejected leave: selected dates fall inside a restricted release window.',
    });
    return;
  }

  final type = (body['type'] as String?)?.toUpperCase() ?? '';
  final startStr = body['startDate'] as String?;
  final endStr = body['endDate'] as String?;
  final reason = (body['reason'] as String?)?.trim() ?? '';

  if (type != 'CASUAL' && type != 'SICK') {
    await _sendJson(request.response, 422, {
      'code': 'VALIDATION_ERROR',
      'message': 'Leave type must be CASUAL or SICK.',
    });
    return;
  }
  if (startStr == null || endStr == null) {
    await _sendJson(request.response, 422, {
      'code': 'VALIDATION_ERROR',
      'message': 'Start date and end date are required.',
    });
    return;
  }
  final start = DateTime.tryParse(startStr);
  final end = DateTime.tryParse(endStr);
  if (start == null || end == null || end.isBefore(start)) {
    await _sendJson(request.response, 422, {
      'code': 'VALIDATION_ERROR',
      'message': 'End date cannot be before start date.',
    });
    return;
  }
  if (reason.replaceAll(RegExp(r'\s+'), '').length < 10) {
    await _sendJson(request.response, 422, {
      'code': 'VALIDATION_ERROR',
      'message': 'Reason must contain at least 10 non-whitespace characters.',
    });
    return;
  }

  final days = end.difference(start).inDays + 1;
  final available = type == 'CASUAL' ? state.casualBalance : state.sickBalance;
  if (days > available) {
    await _sendJson(request.response, 422, {
      'code': 'INSUFFICIENT_BALANCE',
      'message': 'Requested $days days exceeds available $type balance ($available).',
    });
    return;
  }

  // Server-side overlap check.
  for (final existing in state.leaveRequests) {
    if (existing['status'] == 'REJECTED') continue;
    final es = DateTime.parse(existing['startDate'] as String);
    final ee = DateTime.parse(existing['endDate'] as String);
    if (!end.isBefore(es) && !ee.isBefore(start)) {
      await _sendJson(request.response, 422, {
        'code': 'OVERLAPPING_LEAVE',
        'message': 'Selected dates overlap an existing leave request.',
      });
      return;
    }
  }

  if (type == 'CASUAL') {
    state.casualBalance -= days;
  } else {
    state.sickBalance -= days;
  }

  final created = {
    'id': state.nextRecordId('LV'),
    'type': type,
    'startDate': startStr,
    'endDate': endStr,
    'days': days,
    'reason': reason,
    'status': 'PENDING',
    'createdAt': DateTime.now().toUtc().toIso8601String(),
  };
  state.leaveRequests.insert(0, created);
  await _sendJson(request.response, 201, {'request': created});
}
