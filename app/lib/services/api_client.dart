import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_failure.dart';
import 'auth_session_manager.dart';

export 'api_failure.dart';

/// JSON over Dio for the Sarthi API (FD45).
///
/// - Every reply must use the `{ success, message, … }` envelope; anything
///   else is a failure. Server messages are never passed on.
/// - Failures are thrown as [ApiFailure] only.
/// - Authenticated calls take the token from [session], refresh once after a
///   401 and never loop.
/// - No logging interceptor: bodies may hold tokens or personal data.
/// - TLS uses the platform's normal certificate checks; there is no way to
///   turn them off.
class ApiClient {
  ApiClient(AppConfig config, {HttpClientAdapter? adapter})
    : dio = Dio(
        BaseOptions(
          baseUrl: config.apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
          headers: const {'Accept': 'application/json'},
        ),
      ) {
    // Tests replace the transport; the app always uses Dio's default.
    if (adapter != null) dio.httpClientAdapter = adapter;
  }

  final Dio dio;

  /// Set once a backend session exists (backend-connected modes only).
  AuthSessionManager? session;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, Object>? query,
    bool authenticated = true,
  }) => _call('GET', path, query: query, authenticated: authenticated);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, Object?>? body,
    bool authenticated = true,
    String? bearer,
  }) => _call(
    'POST',
    path,
    body: body,
    authenticated: authenticated,
    bearer: bearer,
  );

  Future<Map<String, dynamic>> patch(
    String path, {
    required Map<String, Object?> body,
  }) => _call('PATCH', path, body: body, authenticated: true);

  /// [bearer] sends a given token without refresh (used by sign-out).
  Future<Map<String, dynamic>> _call(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, Object>? query,
    required bool authenticated,
    String? bearer,
  }) async {
    if (bearer != null) {
      return _attempt(method, path, body: body, query: query, token: bearer);
    }
    if (!authenticated) {
      return _attempt(method, path, body: body, query: query);
    }
    final session = this.session;
    final token = await session?.accessTokenForRequest();
    if (session == null || token == null) {
      throw const ApiFailure(ApiErrorKind.unauthorized);
    }
    try {
      return await _attempt(
        method,
        path,
        body: body,
        query: query,
        token: token,
      );
    } on ApiFailure catch (failure) {
      if (failure.kind != ApiErrorKind.unauthorized) rethrow;
      final retry = await session.accessTokenAfterRejection(token);
      if (retry == null) rethrow;
      try {
        return await _attempt(
          method,
          path,
          body: body,
          query: query,
          token: retry,
        );
      } on ApiFailure catch (again) {
        if (again.kind == ApiErrorKind.unauthorized) {
          await session.sessionRejected(retry);
        }
        rethrow;
      }
    }
  }

  Future<Map<String, dynamic>> _attempt(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, Object>? query,
    String? token,
  }) async {
    final Response<dynamic> response;
    try {
      response = await dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
        ),
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
    final data = response.data;
    if (data is! Map<String, dynamic> || data['success'] != true) {
      throw ApiFailure(
        ApiErrorKind.serviceFailed,
        statusCode: response.statusCode,
      );
    }
    return data;
  }

  void dispose() => dio.close(force: true);
}
