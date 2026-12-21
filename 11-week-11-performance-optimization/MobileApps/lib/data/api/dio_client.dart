import 'package:dio/dio.dart';

import 'dart:developer' as developer;

import 'api_endpoints.dart';

/// Factory untuk mengonfigurasi instance [Dio] yang digunakan Data Layer.
///
/// Menjaga konfigurasi base URL, timeout, dan header default terpusat
/// di satu tempat (Single Responsibility Principle).
class DioClient {
  DioClient._();

  static Dio create({
    String baseUrl = ApiEndpoints.baseUrl,
    String apiKey = ApiEndpoints.apiKey,
    Duration timeout = ApiEndpoints.timeout,
  }) {
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(
        timeout,
        'timeout',
        'Timeout API harus lebih besar dari 0 detik.',
      );
    }

    final normalizedBaseUrl = ApiEndpoints.normalizeAndValidateBaseUrl(baseUrl);
    final trimmedKey = apiKey.trim();

    final headers = <String, dynamic>{
      'Accept': 'application/json',
      'Accept-Encoding': 'gzip',
      if (trimmedKey.isNotEmpty) ApiEndpoints.apiKeyHeader: trimmedKey,
    };

    final effectiveConnectTimeout = timeout < ApiEndpoints.connectTimeout
        ? timeout
        : ApiEndpoints.connectTimeout;

    final dio = Dio(
      BaseOptions(
        baseUrl: normalizedBaseUrl,
        connectTimeout: effectiveConnectTimeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
        headers: headers,
      ),
    );
    dio.interceptors.add(_RetryInterceptor(dio: dio));
    return dio;
  }
}

class _RetryInterceptor extends Interceptor {
  final Dio dio;
  static const int maxRetries = 3;

  _RetryInterceptor({required this.dio});

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final retryCount = request.extra['retry_count'] as int? ?? 0;

    if (retryCount >= maxRetries || !_isRetryable(err)) {
      handler.next(err);
      return;
    }

    request.extra['retry_count'] = retryCount + 1;
    final delay = Duration(seconds: 1 << retryCount);

    developer.log(
      'Retry HTTP ke ${request.uri} '
      '(percobaan ${retryCount + 1}/$maxRetries)',
      name: 'DioClient',
      error: err.type,
    );

    await Future<void>.delayed(delay);

    try {
      final response = await dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  bool _isRetryable(DioException err) {
    if (err.type == DioExceptionType.connectionError) {
      return true;
    }
    final statusCode = err.response?.statusCode;
    return statusCode == 502 || statusCode == 503 || statusCode == 504;
  }
}
