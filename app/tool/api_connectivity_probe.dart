import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/services/api_client.dart';

enum _ConnectivityExpectation {
  success,
  serverUnavailable,
  databaseUnavailable,
}

const _expectationValue = String.fromEnvironment(
  'SARTHI_CONNECTIVITY_EXPECTATION',
  defaultValue: 'success',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode) {
    throw StateError('The API connectivity probe is debug-only.');
  }

  final expectation = _parseExpectation(_expectationValue);
  final client = ApiClient(AppConfig.fromEnvironment());
  client.dio.options.validateStatus = (status) => status != null;

  try {
    switch (expectation) {
      case _ConnectivityExpectation.success:
        await _verifySuccess(client.dio);
      case _ConnectivityExpectation.serverUnavailable:
        await _verifyServerUnavailable(client.dio);
      case _ConnectivityExpectation.databaseUnavailable:
        await _verifyDatabaseUnavailable(client.dio);
    }
    debugPrint(
      'SARTHI connectivity probe PASS: ${_expectationLabel(expectation)}',
    );
  } catch (_) {
    debugPrint(
      'SARTHI connectivity probe FAIL: ${_expectationLabel(expectation)}',
    );
    rethrow;
  } finally {
    client.dispose();
  }

  runApp(const SizedBox.shrink());
}

_ConnectivityExpectation _parseExpectation(String value) {
  return switch (value) {
    'success' => _ConnectivityExpectation.success,
    'server-unavailable' => _ConnectivityExpectation.serverUnavailable,
    'database-unavailable' => _ConnectivityExpectation.databaseUnavailable,
    _ => throw FormatException('Invalid SARTHI_CONNECTIVITY_EXPECTATION'),
  };
}

String _expectationLabel(_ConnectivityExpectation expectation) {
  return switch (expectation) {
    _ConnectivityExpectation.success => 'success',
    _ConnectivityExpectation.serverUnavailable => 'server-unavailable',
    _ConnectivityExpectation.databaseUnavailable => 'database-unavailable',
  };
}

Future<void> _verifySuccess(Dio dio) async {
  final health = await dio.get<Object?>('/api/health');
  _expectResponse(
    health,
    statusCode: 200,
    body: const {
      'success': true,
      'message': 'Sarthi API is running',
      'status': 'healthy',
    },
  );

  final readiness = await dio.get<Object?>('/api/ready');
  _expectResponse(
    readiness,
    statusCode: 200,
    body: const {
      'success': true,
      'message': 'Sarthi API is ready',
      'status': 'ready',
    },
  );
}

Future<void> _verifyServerUnavailable(Dio dio) async {
  try {
    await dio.get<Object?>('/api/health');
  } on DioException catch (error) {
    final expectedFailure = switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => true,
      _ => false,
    };
    if (expectedFailure) {
      debugPrint('Expected server connection failure observed.');
      return;
    }
    throw StateError('Unexpected server failure category.');
  }
  throw StateError('The server responded while unavailability was expected.');
}

Future<void> _verifyDatabaseUnavailable(Dio dio) async {
  final health = await dio.get<Object?>('/api/health');
  _expectResponse(
    health,
    statusCode: 200,
    body: const {
      'success': true,
      'message': 'Sarthi API is running',
      'status': 'healthy',
    },
  );

  final readiness = await dio.get<Object?>('/api/ready');
  _expectResponse(
    readiness,
    statusCode: 503,
    body: const {
      'success': false,
      'message': 'Database unavailable',
      'code': 'DATABASE_UNAVAILABLE',
    },
  );
}

void _expectResponse(
  Response<Object?> response, {
  required int statusCode,
  required Map<String, Object> body,
}) {
  final data = response.data;
  if (response.statusCode != statusCode ||
      data is! Map ||
      data.length != body.length ||
      body.entries.any((entry) => data[entry.key] != entry.value)) {
    throw StateError('Unexpected API response.');
  }
}
