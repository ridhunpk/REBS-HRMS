/// Repeatable mock HTTP API scenarios sent via `X-Mock-Scenario` header.
enum MockScenario {
  success(
    id: 'success',
    label: 'Normal (Success)',
    description: 'Standard responses with server-side validation enabled.',
  ),
  slow(
    id: 'slow',
    label: 'Slow Response',
    description: 'Adds ~2.5s delay to simulate a slow mobile network.',
  ),
  timeoutAfterAccept(
    id: 'timeout_after_accept',
    label: 'Timeout After Accept',
    description:
        'Server stores the attendance event, then delays past client timeout.',
  ),
  serverError(
    id: 'server_error',
    label: 'Server Error (500)',
    description: 'Returns HTTP 500 to test retries and error handling.',
  ),
  duplicateAttendance(
    id: 'duplicate_attendance',
    label: 'Duplicate Conflict (409)',
    description:
        'Rejects attendance event with 409 because attendance already exists.',
  ),
  leaveRejected(
    id: 'leave_rejected',
    label: 'Leave Validation Rejection (422)',
    description:
        'Rejects leave request on the server even if local validation passes.',
  );

  const MockScenario({
    required this.id,
    required this.label,
    required this.description,
  });

  final String id;
  final String label;
  final String description;

  static MockScenario fromId(String? id) {
    return MockScenario.values.firstWhere(
      (scenario) => scenario.id == id,
      orElse: () => MockScenario.success,
    );
  }
}
