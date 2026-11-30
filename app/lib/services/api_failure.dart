import 'package:dio/dio.dart';

/// Technical error categories, kept separate from the localized wording
/// (`utils/api_error_labels.dart`). Services map them to their own sealed
/// results; screens never see a server message.
enum ApiErrorKind {
  timeout,
  noConnection,

  /// 401: the session ended or was revoked; sign in again.
  unauthorized,

  /// 403: the account may not do this (for example the wrong role).
  forbidden,
  notFound,

  /// 409: already exists, already pending or no longer pending.
  conflict,

  /// 400, 413 or 422: the server refused the values that were sent.
  invalidInput,

  /// 429: too many tries; [ApiFailure.retryAfter] says how long to wait.
  rateLimited,

  /// 503: the service or its database is not available.
  serviceUnavailable,

  /// Other 5xx, or a reply that does not follow the API envelope.
  serviceFailed,
  cancelled,
  unknown,
}

/// A failed API call, reduced to what the app may act on. It never holds
/// the server's message, a URL, a header or a token.
class ApiFailure implements Exception {
  const ApiFailure(this.kind, {this.code, this.statusCode, this.retryAfter});

  final ApiErrorKind kind;

  /// The backend's stable error code (`LINK_CODE_INVALID`, …), when valid.
  final String? code;
  final int? statusCode;
  final Duration? retryAfter;

  static final _codePattern = RegExp(r'^[A-Z][A-Z0-9_]{0,63}$');

  factory ApiFailure.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiFailure(ApiErrorKind.timeout);
      case DioExceptionType.connectionError:
        return const ApiFailure(ApiErrorKind.noConnection);
      case DioExceptionType.cancel:
        return const ApiFailure(ApiErrorKind.cancelled);
      // A certificate the platform rejects is a server problem; it is never
      // bypassed.
      case DioExceptionType.badCertificate:
        return const ApiFailure(ApiErrorKind.serviceFailed);
      case DioExceptionType.badResponse:
        return fromResponse(error.response);
      case DioExceptionType.unknown:
        return const ApiFailure(ApiErrorKind.unknown);
    }
  }

  /// Reads `{ success: false, code }` and `Retry-After` from an error reply.
  static ApiFailure fromResponse(Response<dynamic>? response) {
    final status = response?.statusCode;
    final data = response?.data;
    final rawCode = data is Map ? data['code'] : null;
    final code = rawCode is String && _codePattern.hasMatch(rawCode)
        ? rawCode
        : null;
    final kind = switch (status) {
      400 || 413 || 422 => ApiErrorKind.invalidInput,
      401 => ApiErrorKind.unauthorized,
      403 => ApiErrorKind.forbidden,
      404 => ApiErrorKind.notFound,
      409 => ApiErrorKind.conflict,
      429 => ApiErrorKind.rateLimited,
      503 => ApiErrorKind.serviceUnavailable,
      _ => ApiErrorKind.serviceFailed,
    };
    return ApiFailure(
      kind,
      code: code,
      statusCode: status,
      retryAfter: kind == ApiErrorKind.rateLimited
          ? _retryAfter(response?.headers.value('retry-after'))
          : null,
    );
  }

  static Duration? _retryAfter(String? value) {
    final seconds = int.tryParse(value?.trim() ?? '');
    if (seconds == null || seconds < 0) return null;
    return Duration(seconds: seconds);
  }

  @override
  String toString() => 'ApiFailure(${kind.name}, $code, $statusCode)';
}
