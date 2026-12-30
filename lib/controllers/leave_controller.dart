import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../core/utils/date_time_utils.dart';
import '../models/leave_models.dart';
import '../services/api/hrms_api_service.dart';
import '../services/connectivity/connectivity_service.dart';
import '../services/storage/local_storage.dart';
import '../services/validation/leave_validator.dart';

/// MVC Controller for leave balances, leave request history (offline cached),
/// client-side validation, and online-only leave submission.
class LeaveController extends ChangeNotifier {
  LeaveController({
    required HrmsApiService apiService,
    required this._storage,
    required ConnectivityService connectivityService,
    required this._companyTodayProvider,
  }) : _api = apiService,
       _connectivity = connectivityService;

  final HrmsApiService _api;
  final LocalStorage _storage;
  final ConnectivityService _connectivity;
  final DateTime Function() _companyTodayProvider;

  LeaveBalance? _balance;
  List<LeaveRequest> _requests = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isOnline = true;
  String? _errorMessage;
  String? _successMessage;

  LeaveBalance? get balance => _balance;
  List<LeaveRequest> get requests => List.unmodifiable(_requests);
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isOnline => _isOnline;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  Future<void> initialize() async {
    _balance = await _storage.getLeaveBalance();
    _requests = await _storage.getLeaveRequests();
    _isOnline = await _connectivity.isOnline;
    notifyListeners();
    await refresh(silentIfCached: true);
  }

  Future<void> refresh({bool silentIfCached = false}) async {
    if (!silentIfCached || _balance == null) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    final online = await _connectivity.isOnline;
    _isOnline = online;
    if (!online) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final balance = await _api.fetchLeaveBalance();
      final requests = await _api.fetchLeaveRequests();
      _balance = balance;
      _requests = requests;
      _errorMessage = null;

      await _storage.saveLeaveBalance(balance);
      await _storage.saveLeaveRequests(requests);
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  LeaveValidationResult validateForm({
    required LeaveType type,
    required DateTime? startDate,
    required DateTime? endDate,
    required String reason,
  }) {
    return LeaveValidator.validate(
      type: type,
      startDate: startDate,
      endDate: endDate,
      reason: reason,
      companyToday: _companyTodayProvider(),
      balance: _balance,
      existingRequests: _requests,
    );
  }

  /// Submits a leave request online only; surfaces server validation errors
  /// even when client-side validation passes.
  Future<String?> submitLeave({
    required LeaveType type,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
  }) async {
    _errorMessage = null;
    _successMessage = null;

    final validation = validateForm(
      type: type,
      startDate: startDate,
      endDate: endDate,
      reason: reason,
    );
    if (!validation.isValid) {
      return validation.firstError;
    }

    final online = await _connectivity.isOnline;
    _isOnline = online;
    if (!online) {
      const msg =
          'Connectivity is required to submit a leave request. Your previous requests remain viewable offline.';
      _errorMessage = msg;
      notifyListeners();
      return msg;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final created = await _api.submitLeaveRequest(
        type: type,
        startDate: DateTimeUtils.formatDateKey(startDate),
        endDate: DateTimeUtils.formatDateKey(endDate),
        reason: reason.trim(),
      );
      _requests = [created, ..._requests];
      await _storage.saveLeaveRequests(_requests);
      await refresh(silentIfCached: true);
      _successMessage =
          'Leave request submitted for ${created.days} day${created.days == 1 ? '' : 's'} (${created.status.label}).';
      return null;
    } on ValidationException catch (e) {
      _errorMessage = e.message;
      return e.message;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return e.message;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}
