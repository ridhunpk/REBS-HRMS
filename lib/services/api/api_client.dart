import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/mock_scenarios.dart';
import '../../core/errors/app_exception.dart';

/// Thin Dio wrapper providing dynamic base URL, timeouts, scenario headers,
/// and consistent error mapping.
class ApiClient {
  ApiClient({
    required this._configProvider,
    required this._scenarioProvider,
    Dio? dio,
  }) : _dio = dio ?? Dio();

  final AppConfig Function() _configProvider;
  final MockScenario Function() _scenarioProvider;
  final Dio _dio;

  String _buildUrl(String path) {
    final base = _configProvider().apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return '$base$normalizedPath';
  }

  Options _options({Map<String, String>? extraHeaders}) {
    final config = _configProvider();
    return Options(
      sendTimeout: config.requestTimeout,
      receiveTimeout: config.requestTimeout,
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: {
        'Accept': 'application/json',
        'X-Employee-Id': config.employeeId,
        'X-Mock-Scenario': _scenarioProvider().id,
        ...?extraHeaders,
      },
      // Handle all status codes explicitly in `_decodeResponse`.
      validateStatus: (_) => true,
    );
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        _buildUrl(path),
        queryParameters: queryParameters,
        options: _options(),
      );
      return _decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        _buildUrl(path),
        data: body,
        options: _options(extraHeaders: extraHeaders),
      );
      return _decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  AppException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiTimeoutException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badResponse:
        final response = e.response;
        if (response != null) {
          return _buildStatusException(response);
        }
        return const NetworkException();
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return NetworkException(
          e.message ?? 'Unable to reach the server. Working in offline mode.',
        );
    }
  }

  Map<String, dynamic> _decodeResponse(Response<dynamic> response) {
    final data = response.data;
    final json = data is Map<String, dynamic>
        ? data
        : data == null
            ? <String, dynamic>{}
            : <String, dynamic>{'data': data};

    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300) {
      return json;
    }

    throw _buildStatusException(response, parsedJson: json);
  }

  AppException _buildStatusException(
    Response<dynamic> response, {
    Map<String, dynamic>? parsedJson,
  }) {
    final data = parsedJson ??
        (response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : <String, dynamic>{});
    final status = response.statusCode ?? 500;
    final message =
        (data['message'] as String?) ??
        (data['error'] as String?) ??
        'Request failed with status $status.';
    final code = data['code'] as String?;

    if (status == 409) {
      return ConflictException(
        message,
        code: code ?? 'CONFLICT',
        statusCode: status,
        details: data,
      );
    }
    if (status == 400 || status == 422) {
      return ValidationException(
        message,
        code: code ?? 'VALIDATION_ERROR',
        statusCode: status,
        details: data,
      );
    }
    if (status >= 500) {
      return ServerException(
        message,
        code: code ?? 'SERVER_ERROR',
        statusCode: status,
        details: data,
      );
    }
    return AppException(message, code: code, statusCode: status, details: data);
  }

  void dispose() {
    _dio.close(force: false);
  }
}
