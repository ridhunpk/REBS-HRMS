import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/attendance_controller.dart';
import '../../controllers/leave_controller.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/leave_models.dart';
import '../widgets/state_views.dart';

class LeaveFormSheet extends StatefulWidget {
  const LeaveFormSheet({super.key});

  @override
  State<LeaveFormSheet> createState() => _LeaveFormSheetState();
}

class _LeaveFormSheetState extends State<LeaveFormSheet> {
  LeaveType _type = LeaveType.casual;
  DateTime? _startDate;
  DateTime? _endDate;
  final TextEditingController _reasonController = TextEditingController();
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final today = context.read<AttendanceController>().companyToday;
    _startDate = today;
    _endDate = today;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final today = context.read<AttendanceController>().companyToday;
    final initial = isStart
        ? (_startDate ?? today)
        : (_endDate ?? _startDate ?? today);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today.subtract(const Duration(days: 30)),
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = picked;
        }
      } else {
        _endDate = picked;
      }
      _submitError = null;
    });
  }

  Future<void> _submit() async {
    final leaveController = context.read<LeaveController>();
    final start = _startDate;
    final end = _endDate;
    if (start == null || end == null) {
      setState(() => _submitError = 'Please select start and end dates.');
      return;
    }

    final error = await leaveController.submitLeave(
      type: _type,
      startDate: start,
      endDate: end,
      reason: _reasonController.text,
    );

    if (!mounted) return;
    if (error != null) {
      setState(() => _submitError = error);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final leave = context.watch<LeaveController>();
    final validation = leave.validateForm(
      type: _type,
      startDate: _startDate,
      endDate: _endDate,
      reason: _reasonController.text,
    );
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Apply for Leave',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!leave.isOnline) ...[
              const MessageBanner(
                message:
                    'You are offline. Submitting a leave request requires internet connectivity.',
                isError: true,
              ),
              const SizedBox(height: 12),
            ],
            if (_submitError != null) ...[
              MessageBanner(
                message: _submitError!,
                isError: true,
                onDismiss: () => setState(() => _submitError = null),
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<LeaveType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Leave Type'),
              items: LeaveType.values
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(
                        '${type.label} (${leave.balance?.availableFor(type) ?? 0} available)',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _type = value;
                  _submitError = null;
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isStart: true),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Start Date',
                        errorText: validation.startDateError,
                        suffixIcon: const Icon(Icons.calendar_today, size: 18),
                      ),
                      child: Text(
                        _startDate != null
                            ? DateTimeUtils.formatShortDate(_startDate!)
                            : 'Select',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isStart: false),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'End Date',
                        errorText: validation.endDateError,
                        suffixIcon: const Icon(Icons.calendar_today, size: 18),
                      ),
                      child: Text(
                        _endDate != null
                            ? DateTimeUtils.formatShortDate(_endDate!)
                            : 'Select',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Requested duration: ${validation.requestedDays} calendar day${validation.requestedDays == 1 ? '' : 's'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (validation.overlapError != null) ...[
              const SizedBox(height: 6),
              Text(
                validation.overlapError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
            if (validation.balanceError != null) ...[
              const SizedBox(height: 6),
              Text(
                validation.balanceError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Reason (min 10 non-whitespace chars)',
                alignLabelWithHint: true,
                errorText: validation.reasonError,
              ),
              onChanged: (_) => setState(() => _submitError = null),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: leave.isSubmitting ? null : _submit,
                child: leave.isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submit Leave Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
