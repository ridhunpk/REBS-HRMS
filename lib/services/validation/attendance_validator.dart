import '../../core/errors/app_exception.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/attendance_record.dart';
import '../../models/employee.dart';
import '../location/location_service.dart';

/// Pure business-rule validator for attendance check-in and check-out.
class AttendanceValidator {
  AttendanceValidator._();

  /// Validates whether [type] is permitted given today's current status.
  static String? validateTransition({
    required TodayAttendanceStatus currentStatus,
    required AttendanceEventType type,
  }) {
    if (type == AttendanceEventType.checkIn) {
      if (currentStatus == TodayAttendanceStatus.checkedIn) {
        return 'You have already checked in today.';
      }
      if (currentStatus == TodayAttendanceStatus.checkedOut) {
        return 'You have already completed attendance for today.';
      }
      return null;
    }

    // CHECK_OUT
    if (currentStatus == TodayAttendanceStatus.notCheckedIn) {
      return 'Check-out is not allowed before checking in.';
    }
    if (currentStatus == TodayAttendanceStatus.checkedOut) {
      return 'You have already checked out today.';
    }
    return null;
  }

  /// Validates that [location] is within the configured office geofence radius.
  static double validateGeofence({
    required GeoPoint location,
    required OfficeConfig office,
  }) {
    final distance = DateTimeUtils.distanceMeters(
      startLat: location.latitude,
      startLng: location.longitude,
      endLat: office.latitude,
      endLng: office.longitude,
    );
    if (distance > office.radiusMeters) {
      throw LocationException(
        'You are ${distance.toStringAsFixed(0)}m from ${office.name}. '
        'Attendance is permitted only within ${office.radiusMeters.toStringAsFixed(0)}m.',
        kind: LocationErrorKind.outsideGeofence,
        distanceMeters: distance,
      );
    }
    return distance;
  }
}
