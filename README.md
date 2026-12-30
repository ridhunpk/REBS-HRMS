# REBS HRMS — Offline-Capable Employee Workspace

Flutter employee workspace implementing **MVC architecture** with **Provider** state management, offline Hive persistence, ordered idempotent attendance sync, geofenced check-in/out, and leave management against a local mock HTTP API via Dio.

## Demo Video
https://drive.google.com/file/d/11ya_aP-cInbOKn1iZczu0Cxyz4wY5vE0/view?usp=drivesdk

## Architecture (MVC + Provider)

- **Models (`lib/models/`)**: Immutable domain entities (`Employee`, `OfficeConfig`, `AttendanceRecord`, `AttendanceEvent`, `LeaveBalance`, `LeaveRequest`, `SyncResult`).
- **Services (`lib/services/`)**: Isolated data and platform layers behind abstract interfaces for testability:
  - `api/`: `ApiClient` (`dio` wrapper with timeouts, scenario headers, typed errors) and `DioHrmsApiService`.
  - `storage/`: `HiveStorage` (`hive_flutter`) persisting cached dashboard/history/leave data and the FIFO attendance event queue.
  - `location/`: `DeviceLocationService` (`geolocator`) handling permissions, disabled GPS, unavailable fixes, and reviewer simulation.
  - `connectivity/`: `DeviceConnectivityService` (`connectivity_plus`) triggering auto-sync when connectivity returns.
  - `sync/`: `SyncEngine` enforcing ordered delivery, idempotent retries, and 409/422 conflict handling.
  - `validation/`: Pure Dart `AttendanceValidator` and `LeaveValidator`.
- **Controllers (`lib/controllers/`)**: `ChangeNotifier` classes (`SettingsController`, `AttendanceController`, `LeaveController`) wired globally via `MultiProvider`.
- **Views (`lib/views/`)**: Stateless/form UI components using `context.watch` / `context.read` / `context.select` with no business logic in `build()`. Responsive `NavigationBar` (phones) / `NavigationRail` (≥720dp tablets).

### Why Provider?
Lightweight, idiomatic Flutter state management with minimal boilerplate, clear separation between `ChangeNotifier` controllers and views, and straightforward dependency injection in widget tests.

### Project Folder Structure (MVC)
```text
rebs_hrms/
├── lib/
│   ├── main.dart                     # App entry point & Hive initialization
│   ├── app.dart                      # Root MaterialApp & MultiProvider wiring
│   ├── core/                         # Shared config, constants, errors, theme & utils
│   │   ├── config/
│   │   │   └── app_config.dart
│   │   ├── constants/
│   │   │   └── mock_scenarios.dart
│   │   ├── errors/
│   │   │   └── app_exception.dart
│   │   ├── theme/
│   │   │   └── app_theme.dart
│   │   └── utils/
│   │       └── date_time_utils.dart
│   ├── models/                       # M — Immutable domain models
│   │   ├── attendance_record.dart
│   │   ├── employee.dart
│   │   ├── leave_models.dart
│   │   └── sync_result.dart
│   ├── controllers/                  # C — ChangeNotifier state & orchestration
│   │   ├── attendance_controller.dart
│   │   ├── leave_controller.dart
│   │   └── settings_controller.dart
│   ├── views/                        # V — Screens, sheets & reusable UI widgets
│   │   ├── home_shell.dart
│   │   ├── splash/
│   │   │   └── splash_view.dart
│   │   ├── dashboard/
│   │   │   └── dashboard_view.dart
│   │   ├── attendance/
│   │   │   └── attendance_view.dart
│   │   ├── leave/
│   │   │   ├── leave_view.dart
│   │   │   └── leave_form_sheet.dart
│   │   ├── settings/
│   │   │   └── settings_view.dart
│   │   └── widgets/
│   │       ├── state_views.dart
│   │       └── status_badge.dart
│   └── services/                     # Data, storage, platform, sync & validation layers
│       ├── api/
│       │   ├── api_client.dart
│       │   └── hrms_api_service.dart
│       ├── connectivity/
│       │   └── connectivity_service.dart
│       ├── location/
│       │   └── location_service.dart
│       ├── storage/
│       │   ├── hive_storage.dart
│       │   └── local_storage.dart
│       ├── sync/
│       │   └── sync_engine.dart
│       └── validation/
│           ├── attendance_validator.dart
│           └── leave_validator.dart
├── mock_api/
│   └── server.dart                   # Pure Dart local mock HTTP server
└── test/                             # Unit & widget tests
    ├── attendance_rules_test.dart
    ├── dashboard_widget_test.dart
    └── leave_validator_test.dart
```

## Offline Sync, Event Identity & Idempotency

- Each check-in/check-out generates an immutable **UUIDv4 `eventId`** stored as the unique key in Hive's `attendance_events` box alongside a persisted monotonic `seq` counter.
- Events transition between **Pending Sync**, **Synced**, and **Rejected**.
- **Ordered Delivery**: `SyncEngine` drains pending events in FIFO `seq` order. If a day's `CHECK_IN` fails or is rejected, subsequent `CHECK_OUT` events for that day stay blocked to prevent out-of-order server writes.
- **Timeout Recovery**: On HTTP timeout (`timeout_after_accept`), the event remains `PENDING` with the **exact same `eventId`** (`Idempotency-Key` header + body). When retried, the server recognizes the already-processed `eventId` and returns `200 OK` (`deduplicated: true`) without creating duplicate records.
- **Conflicts**: HTTP `409` / `422` mark the event `REJECTED` with the server reason instead of retrying indefinitely.

## Production Server Validation Requirements

Device-side checks improve UX only. A production backend **must** re-validate:
1. Authenticated employee identity (never trust client `X-Employee-Id`).
2. Server-side clock & company timezone date determination (clients can spoof device time).
3. Geofence distance against authoritative office coordinates (and mock-location/integrity signals if required).
4. Single session per day and `CHECK_IN` → `CHECK_OUT` state transitions inside a DB transaction.
5. Idempotency key uniqueness scoped per employee.
6. Leave balance sufficiency, date validity, minimum reason length, and overlap checks atomically.

## Running the Mock HTTP API

Pure Dart server (`dart:io`, zero extra dependencies):

```bash
dart run mock_api/server.dart
```

Default listen address: `http://0.0.0.0:8080`.
- Android Emulator URL: `http://10.0.2.2:8080` (app default)
- Physical Android device: `http://<your-machine-lan-ip>:8080` (editable inside the app's **Lab** tab)

### Endpoints
| Method | Endpoint | Purpose |
| --- | --- | --- |
| `GET` | `/employee/me` | Preconfigured employee & office config |
| `GET` | `/attendance?month=YYYY-MM` | Monthly attendance records |
| `POST` | `/attendance/events` | Submit idempotent check-in/check-out event |
| `GET` | `/leave/balance` | Casual & sick leave balance |
| `GET` | `/leave/requests` | Existing leave requests |
| `POST` | `/leave/requests` | Submit leave request with server validation |
| `POST` | `/mock/reset` | Reset mock server state |
| `GET` | `/health` | Health check |

### Repeatable Mock Scenarios
Switch scenarios directly in the app's **Lab** tab (sent via `X-Mock-Scenario` header) or via `DEFAULT_SCENARIO` env var:
- `success`: Normal responses with full server validation.
- `slow`: Adds 2.5s latency.
- `timeout_after_accept`: Commits attendance event on server, then delays 9s (past 6s client timeout) to demonstrate idempotent retry recovery.
- `server_error`: Returns HTTP `500`.
- `duplicate_attendance`: Returns HTTP `409`.
- `leave_rejected`: Returns HTTP `422` even when client validation passes.

## Simulating Locations (Reviewer Lab)

Open the **Lab** tab in the app to switch GPS source without rebuilding:
- **At Office (Inside 200m)** — default simulated point ~25m from office.
- **Outside Office (~650m)** — triggers geofence rejection.
- **Custom Coordinates** — enter any latitude/longitude.
- **Device GPS** — uses real `geolocator` hardware & permission flow.

Office latitude, longitude, and allowed radius (default 200m) are also editable in **Lab**.

## Running & Testing

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Output APK: `build/app/outputs/flutter-apk/app-debug.apk`.

## Dependencies
- `provider`: MVC controller state propagation.
- `dio`: HTTP client for mock API integration with timeouts and error mapping.
- `hive_flutter`: Fast local key-value persistence for offline cache & FIFO event queue.
- `connectivity_plus`: Network change detection for auto-sync.
- `geolocator`: Real GPS coordinates and Android permission handling.

## Assumptions, Limitations & Trade-offs
- Single preconfigured employee (`EMP-1042`, no login/auth flow).
- One attendance session per day, no overnight shifts, configurable timezone (`IST UTC+05:30` default).
- All calendar days count as leave days (weekends/holidays ignored).
- Background sync while the app is terminated is out of scope (auto-sync runs while app is alive + manual **Sync Now**).
- Mock server stores data in memory and resets on restart or `POST /mock/reset`.
- `android:usesCleartextTraffic="true"` is enabled solely for local HTTP mock API testing on Android.
- **Time spent**: ~1 session (implemented end-to-end with core tests and debug APK build).
