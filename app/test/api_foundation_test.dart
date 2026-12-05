import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/auth_tokens.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/api_auth_service.dart';
import 'package:sarthi/services/auth_api.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/backend_session_service.dart';
import 'package:sarthi/services/auth_session_manager.dart';
import 'package:sarthi/services/secure_token_store.dart';
import 'package:sarthi/utils/identifier_normalizer.dart';

import 'application_foundation_test.dart' show FakeSecureStorage;
import 'helpers/fake_speech_call.dart';

/// Phase 3I.2B: the API foundation against a fake transport. No request
/// leaves the test; the shapes follow AUTH_API.md and ARCHITECTURE.md at
/// backend `a321be0`. Tokens here are made-up test strings.
class FakeTransport implements HttpClientAdapter {
  FakeTransport(this.handler);

  FutureOr<ResponseBody> Function(RequestOptions request) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody reply(
  int status,
  Object body, {
  Map<String, List<String>> headers = const {},
}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    ...headers,
  },
);

ResponseBody failure(int status, String code, {String? retryAfter}) => reply(
  status,
  {'success': false, 'message': 'Server words never shown', 'code': code},
  headers: {
    'retry-after': ?(retryAfter == null ? null : [retryAfter]),
  },
);

final now = DateTime.utc(2026, 11, 27, 10);

Map<String, Object?> tokenReply(String access, String refresh) => {
  'success': true,
  'message': 'Session refreshed',
  'tokenType': 'Bearer',
  'accessToken': access,
  'accessTokenExpiresIn': 900,
  'refreshToken': refresh,
  'refreshTokenExpiresAt': '2026-12-27T10:00:00.000Z',
  'user': {'id': '42', 'role': 'traveller', 'displayName': 'Test'},
};

Map<String, Object?> authReply(String access, String refresh) => {
  ...tokenReply(access, refresh),
  'user': {
    'id': '42',
    'role': 'traveller',
    'displayName': 'Test Traveller',
    'email': 'test@example.com',
    'mobile': null,
  },
};

AuthTokens tokens(String access, String refresh, {DateTime? accessUntil}) =>
    AuthTokens(
      accessToken: access,
      accessExpiresAt: accessUntil ?? now.add(const Duration(minutes: 15)),
      refreshToken: refresh,
      refreshExpiresAt: now.add(const Duration(days: 30)),
      userId: '42',
      role: UserRole.traveller,
    );

AppConfig devConfig() => AppConfig(
  apiBaseUrl: 'http://localhost:3000',
  isProduction: false,
  mode: AppMode.development,
);

/// An API client with a session whose refresh goes through the same fake
/// transport, as it will in the app.
({
  ApiClient client,
  AuthSessionManager session,
  FakeTransport transport,
  FakeSecureStorage storage,
  List<SessionEndReason> ended,
})
connected(FutureOr<ResponseBody> Function(RequestOptions) handler) {
  final transport = FakeTransport(handler);
  final client = ApiClient(devConfig(), adapter: transport);
  final storage = FakeSecureStorage();
  final ended = <SessionEndReason>[];
  final session = AuthSessionManager(
    store: SecureTokenStore(backend: storage),
    refresh: AuthApi(client, clock: () => now).refresh,
    clock: () => now,
    onEnded: ended.add,
  );
  client.session = session;
  return (
    client: client,
    session: session,
    transport: transport,
    storage: storage,
    ended: ended,
  );
}

String? bearerOf(RequestOptions request) =>
    request.headers['Authorization'] as String?;

void main() {
  group('integration modes', () {
    test('prototype keeps the testing placeholder; release needs HTTPS', () {
      final testing = AppConfig(
        apiBaseUrl: 'https://api.sarthi.invalid',
        isProduction: true,
      );
      expect(testing.mode, AppMode.prototype);
      expect(testing.mode.usesBackend, isFalse);
      expect(
        () =>
            AppConfig(apiBaseUrl: 'http://localhost:3000', isProduction: true),
        throwsStateError,
      );
    });

    test('development needs a real address and HTTPS except localhost', () {
      expect(devConfig().apiBaseUrl, 'http://localhost:3000');
      expect(
        AppConfig(
          apiBaseUrl: 'https://staging.example.org',
          isProduction: true,
          mode: AppMode.development,
        ).mode.usesBackend,
        isTrue,
      );
      for (final url in [
        'https://api.sarthi.invalid',
        'http://192.168.1.20:3000',
        'http://10.0.2.2:3000',
        'http://127.0.0.1:3000',
      ]) {
        expect(
          () => AppConfig(
            apiBaseUrl: url,
            isProduction: false,
            mode: AppMode.development,
          ),
          throwsStateError,
          reason: url,
        );
      }
    });

    test('production needs a release build and a public HTTPS host', () {
      expect(
        () => AppConfig(
          apiBaseUrl: 'https://api.example.org',
          isProduction: false,
          mode: AppMode.production,
        ),
        throwsStateError,
      );
      expect(
        () => AppConfig(
          apiBaseUrl: 'https://localhost',
          isProduction: true,
          mode: AppMode.production,
        ),
        throwsStateError,
      );
      expect(
        AppConfig(
          apiBaseUrl: 'https://api.example.org',
          isProduction: true,
          mode: AppMode.production,
        ).apiBaseUrl,
        'https://api.example.org',
      );
      expect(() => AppMode.parse('mock'), throwsFormatException);
      expect(AppMode.parse('development'), AppMode.development);
    });

    testWidgets('a backend-connected app never falls back to mocks', (
      tester,
    ) async {
      await tester.pumpWidget(
        SarthiApp(
          config: devConfig(),
          tokenStore: SecureTokenStore(backend: FakeSecureStorage()),
          speechService: FakeSpeechService(),
          callService: FakeCallService(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SarthiApp), findsOneWidget);
    });

    testWidgets('prototype mode uses the session-only mocks', (tester) async {
      await tester.pumpWidget(
        SarthiApp(
          config: AppConfig(
            apiBaseUrl: AppConfig.localApiBaseUrl,
            isProduction: false,
          ),
          speechService: FakeSpeechService(),
          callService: FakeCallService(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(Scaffold), findsWidgets);
    });
  });

  group('error mapping', () {
    ApiFailure from(int status, String code, {String? retryAfter}) =>
        ApiFailure.fromResponse(
          Response(
            requestOptions: RequestOptions(),
            statusCode: status,
            data: {'success': false, 'message': 'x', 'code': code},
            headers: Headers.fromMap({
              'retry-after': ?(retryAfter == null ? null : [retryAfter]),
            }),
          ),
        );

    test('statuses become categories and keep the stable code', () {
      expect(from(400, 'LINK_CODE_INVALID').kind, ApiErrorKind.invalidInput);
      expect(from(400, 'LINK_CODE_INVALID').code, 'LINK_CODE_INVALID');
      expect(from(401, 'ACCESS_TOKEN_INVALID').kind, ApiErrorKind.unauthorized);
      expect(from(403, 'ROLE_FORBIDDEN').kind, ApiErrorKind.forbidden);
      expect(from(404, 'LINK_NOT_FOUND').kind, ApiErrorKind.notFound);
      expect(from(409, 'LINK_ALREADY_ACTIVE').kind, ApiErrorKind.conflict);
      expect(from(422, 'PASSWORD_TOO_SHORT').kind, ApiErrorKind.invalidInput);
      expect(
        from(503, 'REGISTRATION_VERIFICATION_REQUIRED').kind,
        ApiErrorKind.serviceUnavailable,
      );
      expect(
        from(500, 'INTERNAL_SERVER_ERROR').kind,
        ApiErrorKind.serviceFailed,
      );
    });

    test('429 carries Retry-After; odd codes are dropped', () {
      final limited = from(429, 'LOGIN_RATE_LIMITED', retryAfter: '120');
      expect(limited.kind, ApiErrorKind.rateLimited);
      expect(limited.retryAfter, const Duration(seconds: 120));
      expect(from(429, 'X', retryAfter: 'soon').retryAfter, isNull);
      expect(from(400, 'select * from users').code, isNull);
      expect('${from(409, 'LINK_ALREADY_ACTIVE')}', isNot(contains('x')));
    });
  });

  group('API client', () {
    test('reads the success envelope and sends JSON', () async {
      final transport = FakeTransport(
        (_) => reply(200, {'success': true, 'message': 'OK', 'status': 'ok'}),
      );
      final client = ApiClient(devConfig(), adapter: transport);
      final data = await client.get('/api/health', authenticated: false);
      expect(data['status'], 'ok');
      expect(transport.requests.single.headers['Accept'], 'application/json');
      expect(bearerOf(transport.requests.single), isNull);
    });

    test('a reply without the envelope is a failure, not data', () async {
      for (final body in <Object>[
        {'status': 'ok'},
        {'success': false},
        ['not', 'an', 'object'],
      ]) {
        final client = ApiClient(
          devConfig(),
          adapter: FakeTransport((_) => reply(200, body)),
        );
        await expectLater(
          client.get('/api/x', authenticated: false),
          throwsA(
            isA<ApiFailure>().having(
              (f) => f.kind,
              'kind',
              ApiErrorKind.serviceFailed,
            ),
          ),
        );
      }
    });

    test('network failures become categories', () async {
      final client = ApiClient(
        devConfig(),
        adapter: FakeTransport(
          (request) => throw DioException.connectionError(
            requestOptions: request,
            reason: 'refused',
          ),
        ),
      );
      await expectLater(
        client.get('/api/x', authenticated: false),
        throwsA(
          isA<ApiFailure>().having(
            (f) => f.kind,
            'kind',
            ApiErrorKind.noConnection,
          ),
        ),
      );
    });

    test(
      'an authenticated call without a session is refused locally',
      () async {
        final transport = FakeTransport((_) => reply(200, {'success': true}));
        final client = ApiClient(devConfig(), adapter: transport);
        await expectLater(
          client.get('/api/profile'),
          throwsA(
            isA<ApiFailure>().having(
              (f) => f.kind,
              'kind',
              ApiErrorKind.unauthorized,
            ),
          ),
        );
        expect(transport.requests, isEmpty);
      },
    );
  });

  group('authentication adapter (mocked HTTP)', () {
    test(
      'password recovery uses OTP authorization without storing secrets',
      () async {
        final transport = FakeTransport((request) {
          switch (request.path) {
            case '/api/auth/password-reset/request':
              expect(request.data, {
                'role': 'traveller',
                'email': 'test@example.com',
                'locale': 'ne',
              });
              return reply(202, {
                'success': true,
                'message': 'Conditional request accepted',
                'cooldownSeconds': 60,
                'expiresInSeconds': 300,
              });
            case '/api/auth/password-reset/resend':
              return reply(202, {
                'success': true,
                'message': 'Conditional request accepted',
                'cooldownSeconds': 60,
                'expiresInSeconds': 300,
              });
            case '/api/auth/password-reset/verify':
              expect(request.data, containsPair('otp', '123456'));
              return reply(200, {
                'success': true,
                'message': 'Reset code verified',
                'resetAuthorization': 'server-reset-authorization',
                'expiresInSeconds': 600,
              });
            case '/api/auth/password-reset/complete':
              expect(request.data, {
                'resetAuthorization': 'server-reset-authorization',
                'newPassword': 'a new secure passphrase',
              });
              return reply(200, {
                'success': true,
                'message': 'Password reset completed',
              });
          }
          throw StateError('Unexpected request ${request.path}');
        });
        final storage = FakeSecureStorage();
        final service = ApiAuthService(
          ApiClient(devConfig(), adapter: transport),
          SecureTokenStore(backend: storage),
        );
        final requested = await service.requestPasswordReset(
          role: UserRole.traveller,
          identifier: ' TEST@EXAMPLE.COM ',
          locale: 'ne',
        );
        expect(requested, isA<ResetAccepted>());
        expect((requested as ResetAccepted).cooldownSeconds, 60);
        expect(
          await service.requestPasswordReset(
            role: UserRole.traveller,
            identifier: 'test@example.com',
            locale: 'en',
            resend: true,
          ),
          isA<ResetAccepted>(),
        );
        final verified = await service.verifyResetCode(
          role: UserRole.traveller,
          identifier: 'test@example.com',
          code: '123456',
        );
        expect(verified, isA<ResetVerified>());
        expect(
          await service.completePasswordReset(
            resetAuthorization: (verified as ResetVerified).resetAuthorization,
            newPassword: 'a new secure passphrase',
          ),
          isA<ResetAccepted>(),
        );
        expect(storage.values, isEmpty);
        expect(transport.requests.map((request) => request.path), [
          '/api/auth/password-reset/request',
          '/api/auth/password-reset/resend',
          '/api/auth/password-reset/verify',
          '/api/auth/password-reset/complete',
        ]);
      },
    );

    test(
      'password recovery maps expiry, lockout, rate, and network failures',
      () async {
        for (final entry in [
          (422, 'PASSWORD_RESET_CODE_EXPIRED', isA<ResetExpiredCode>()),
          (
            429,
            'PASSWORD_RESET_ATTEMPTS_EXCEEDED',
            isA<ResetAttemptsExceeded>(),
          ),
        ]) {
          final service = ApiAuthService(
            ApiClient(
              devConfig(),
              adapter: FakeTransport((_) => failure(entry.$1, entry.$2)),
            ),
            SecureTokenStore(backend: FakeSecureStorage()),
          );
          expect(
            await service.verifyResetCode(
              role: UserRole.caretaker,
              identifier: 'test@example.com',
              code: '123456',
            ),
            entry.$3,
          );
        }
        final limited = ApiAuthService(
          ApiClient(
            devConfig(),
            adapter: FakeTransport(
              (_) => failure(429, 'PASSWORD_RESET_COOLDOWN', retryAfter: '42'),
            ),
          ),
          SecureTokenStore(backend: FakeSecureStorage()),
        );
        final limitedResult = await limited.requestPasswordReset(
          role: UserRole.traveller,
          identifier: 'test@example.com',
          locale: 'en',
        );
        expect(limitedResult, isA<ResetRateLimited>());
        expect((limitedResult as ResetRateLimited).retryAfter.inSeconds, 42);
        final offline = ApiAuthService(
          ApiClient(
            devConfig(),
            adapter: FakeTransport(
              (request) => throw DioException.connectionError(
                requestOptions: request,
                reason: 'offline',
              ),
            ),
          ),
          SecureTokenStore(backend: FakeSecureStorage()),
        );
        expect(
          await offline.requestPasswordReset(
            role: UserRole.caretaker,
            identifier: 'test@example.com',
            locale: 'en',
          ),
          isA<ResetUnavailable>(),
        );
      },
    );

    test(
      'registration normalizes a mobile and revokes its server session',
      () async {
        final transport = FakeTransport((request) {
          if (request.path == '/api/auth/register') {
            expect(request.data, containsPair('mobile', '+9779812345678'));
            expect(request.data, containsPair('email', 'test@example.com'));
            return reply(
              201,
              authReply('registration-access', 'unused-refresh'),
            );
          }
          expect(request.path, '/api/auth/logout');
          expect(bearerOf(request), 'Bearer registration-access');
          return reply(200, {'success': true, 'message': 'Logged out'});
        });
        final storage = FakeSecureStorage();
        final service = ApiAuthService(
          ApiClient(devConfig(), adapter: transport),
          SecureTokenStore(backend: storage),
        );
        expect(
          await service.register(
            role: UserRole.traveller,
            name: ' Test Traveller ',
            email: 'test@example.com',
            mobile: '98 1234 5678',
            password: 'a safe test passphrase',
          ),
          isA<RegisterSuccess>(),
        );
        expect(storage.values, isEmpty);
        expect(transport.requests.map((r) => r.path), [
          '/api/auth/register',
          '/api/auth/logout',
        ]);
      },
    );

    test(
      'registration validation is not reported as service downtime',
      () async {
        final transport = FakeTransport(
          (_) => failure(422, 'VALIDATION_ERROR'),
        );
        final service = ApiAuthService(
          ApiClient(devConfig(), adapter: transport),
          SecureTokenStore(backend: FakeSecureStorage()),
        );

        expect(
          await service.register(
            role: UserRole.caretaker,
            name: 'Test Caretaker',
            email: 'caretaker@example.com',
            mobile: '9898000000',
            password: 'a safe test passphrase',
          ),
          isA<RegisterInvalidDetails>(),
        );
        expect(transport.requests, isEmpty, reason: 'rejected on the phone');

        expect(
          await service.register(
            role: UserRole.caretaker,
            name: 'Test Caretaker',
            email: 'caretaker@example.com',
            mobile: '9800000000',
            password: 'a safe test passphrase',
          ),
          isA<RegisterInvalidDetails>(),
        );
        expect(transport.requests.single.path, '/api/auth/register');
      },
    );

    test(
      'sign-in stores tokens and restore validates the account with me',
      () async {
        final transport = FakeTransport((request) {
          if (request.path == '/api/auth/login') {
            expect(
              request.data,
              containsPair('identifier', 'test@example.com'),
            );
            return reply(200, authReply('access-1', 'refresh-1'));
          }
          expect(request.path, '/api/auth/me');
          expect(bearerOf(request), 'Bearer access-1');
          return reply(200, {
            'success': true,
            'message': 'Authenticated user',
            'user': authReply('x', 'y')['user'],
          });
        });
        final storage = FakeSecureStorage();
        final service = ApiAuthService(
          ApiClient(devConfig(), adapter: transport),
          SecureTokenStore(backend: storage),
        );
        final signedIn = await service.signIn(
          role: UserRole.traveller,
          identifier: ' TEST@EXAMPLE.COM ',
          password: 'a safe test passphrase',
        );
        expect(signedIn, isA<SignInSuccess>());
        expect(storage.values, contains(SecureTokenStore.sessionKey));

        final restored = ApiAuthService(
          ApiClient(devConfig(), adapter: transport),
          SecureTokenStore(backend: storage),
        );
        expect(await restored.restoreSession(), isA<SessionRestored>());
      },
    );

    test(
      'localized screens receive stable rejected and limited outcomes',
      () async {
        for (final entry in [
          (401, 'AUTHENTICATION_FAILED'),
          (429, 'LOGIN_RATE_LIMITED'),
        ]) {
          final service = ApiAuthService(
            ApiClient(
              devConfig(),
              adapter: FakeTransport((_) => failure(entry.$1, entry.$2)),
            ),
            SecureTokenStore(backend: FakeSecureStorage()),
          );
          final result = await service.signIn(
            role: UserRole.traveller,
            identifier: 'test@example.com',
            password: 'wrong',
          );
          expect(
            result,
            entry.$1 == 401 ? isA<SignInRejected>() : isA<SignInRateLimited>(),
          );
        }
      },
    );

    test(
      'a valid stored session reopens its matching account offline',
      () async {
        final storage = FakeSecureStorage();
        final store = SecureTokenStore(backend: storage);
        final online = ApiAuthService(
          ApiClient(
            devConfig(),
            adapter: FakeTransport((request) {
              expect(request.path, '/api/auth/login');
              return reply(200, authReply('access-1', 'refresh-1'));
            }),
          ),
          store,
        );
        expect(
          await online.signIn(
            role: UserRole.traveller,
            identifier: 'test@example.com',
            password: 'a safe test passphrase',
          ),
          isA<SignInSuccess>(),
        );

        final offline = ApiAuthService(
          ApiClient(
            devConfig(),
            adapter: FakeTransport(
              (request) => throw DioException.connectionError(
                requestOptions: request,
                reason: 'offline',
              ),
            ),
          ),
          store,
        );
        final restored = await offline.restoreSession();
        expect(restored, isA<SessionRestored>());
        expect((restored as SessionRestored).account.id, '42');
        expect(restored.account.name, 'Test Traveller');
      },
    );
  });

  group('session', () {
    test('sends the bearer token and refreshes once after a 401', () async {
      final api = connected((request) {
        if (request.path == '/api/auth/refresh') {
          expect(request.data, {'refreshToken': 'refresh-1'});
          return reply(200, tokenReply('access-2', 'refresh-2'));
        }
        return bearerOf(request) == 'Bearer access-2'
            ? reply(200, {'success': true, 'message': 'OK'})
            : failure(401, 'ACCESS_TOKEN_INVALID');
      });
      await api.session.start(tokens('access-1', 'refresh-1'));
      await api.client.get('/api/profile');
      expect(api.transport.requests.map((r) => r.path), [
        '/api/profile',
        '/api/auth/refresh',
        '/api/profile',
      ]);
      // The rotated pair replaces the old one in secure storage.
      final stored = await SecureTokenStore(backend: api.storage).readSession();
      expect(stored!.refreshToken, 'refresh-2');
      expect(api.ended, isEmpty);
    });

    test('concurrent 401s share one refresh', () async {
      final release = Completer<void>();
      final api = connected((request) async {
        if (request.path == '/api/auth/refresh') {
          await release.future;
          return reply(200, tokenReply('access-2', 'refresh-2'));
        }
        return bearerOf(request) == 'Bearer access-2'
            ? reply(200, {'success': true})
            : failure(401, 'ACCESS_TOKEN_INVALID');
      });
      await api.session.start(tokens('access-1', 'refresh-1'));
      final calls = [for (var i = 0; i < 3; i++) api.client.get('/api/links')];
      await Future<void>.delayed(Duration.zero);
      release.complete();
      await Future.wait(calls);
      expect(
        api.transport.requests.where((r) => r.path == '/api/auth/refresh'),
        hasLength(1),
      );
    });

    test('a refused refresh ends the session and clears storage', () async {
      final api = connected(
        (request) => request.path == '/api/auth/refresh'
            ? failure(401, 'REFRESH_TOKEN_INVALID')
            : failure(401, 'ACCESS_TOKEN_INVALID'),
      );
      await api.session.start(tokens('access-1', 'refresh-1'));
      await expectLater(
        api.client.get('/api/profile'),
        throwsA(isA<ApiFailure>()),
      );
      expect(api.session.hasSession, isFalse);
      expect(api.ended, [SessionEndReason.revoked]);
      expect(api.storage.values, isEmpty);
    });

    test('a second 401 after refreshing stops without looping', () async {
      final api = connected(
        (request) => request.path == '/api/auth/refresh'
            ? reply(200, tokenReply('access-2', 'refresh-2'))
            : failure(401, 'ACCESS_TOKEN_INVALID'),
      );
      await api.session.start(tokens('access-1', 'refresh-1'));
      await expectLater(
        api.client.get('/api/profile'),
        throwsA(isA<ApiFailure>()),
      );
      expect(api.transport.requests, hasLength(3));
      expect(api.ended, [SessionEndReason.revoked]);
    });

    test(
      'a stale second 401 cannot revoke a newer concurrent session',
      () async {
        final staleRetryStarted = Completer<void>();
        final releaseStaleRetry = Completer<void>();
        var refreshes = 0;
        final api = connected((request) async {
          if (request.path == '/api/auth/refresh') {
            refreshes++;
            return refreshes == 1
                ? reply(200, tokenReply('access-2', 'refresh-2'))
                : reply(200, tokenReply('access-3', 'refresh-3'));
          }
          final bearer = bearerOf(request);
          if (bearer == 'Bearer access-1') {
            return failure(401, 'ACCESS_TOKEN_INVALID');
          }
          if (bearer == 'Bearer access-2') {
            if (!staleRetryStarted.isCompleted) staleRetryStarted.complete();
            await releaseStaleRetry.future;
            return failure(401, 'ACCESS_TOKEN_INVALID');
          }
          return reply(200, {'success': true});
        });
        await api.session.start(tokens('access-1', 'refresh-1'));
        final stale = api.client.get('/api/profile');
        await staleRetryStarted.future;
        expect(
          await api.session.accessTokenAfterRejection('access-2'),
          'access-3',
        );
        releaseStaleRetry.complete();
        await expectLater(stale, throwsA(isA<ApiFailure>()));

        expect(api.session.hasSession, isTrue);
        expect(api.ended, isEmpty);
        await expectLater(api.client.get('/api/profile'), completes);
      },
    );

    test('a network failure while refreshing keeps the session', () async {
      final api = connected(
        (request) => request.path == '/api/auth/refresh'
            ? throw DioException.connectionError(
                requestOptions: request,
                reason: 'offline',
              )
            : failure(401, 'ACCESS_TOKEN_INVALID'),
      );
      await api.session.start(tokens('access-1', 'refresh-1'));
      await expectLater(
        api.client.get('/api/profile'),
        throwsA(
          isA<ApiFailure>().having(
            (f) => f.kind,
            'kind',
            ApiErrorKind.noConnection,
          ),
        ),
      );
      expect(api.session.hasSession, isTrue);
      expect(api.ended, isEmpty);
    });

    test('an access token about to expire is refreshed first', () async {
      final api = connected(
        (request) => request.path == '/api/auth/refresh'
            ? reply(200, tokenReply('access-2', 'refresh-2'))
            : reply(200, {'success': true}),
      );
      await api.session.start(
        tokens(
          'access-1',
          'refresh-1',
          accessUntil: now.add(const Duration(seconds: 10)),
        ),
      );
      await api.client.get('/api/profile');
      expect(api.transport.requests.map((r) => r.path), [
        '/api/auth/refresh',
        '/api/profile',
      ]);
      expect(bearerOf(api.transport.requests.last), 'Bearer access-2');
    });

    test('a refresh reply for another account ends the session', () async {
      final other = tokenReply('access-2', 'refresh-2');
      other['user'] = {'id': '7', 'role': 'traveller'};
      final api = connected(
        (request) => request.path == '/api/auth/refresh'
            ? reply(200, other)
            : failure(401, 'ACCESS_TOKEN_INVALID'),
      );
      await api.session.start(tokens('access-1', 'refresh-1'));
      await expectLater(
        api.client.get('/api/profile'),
        throwsA(isA<ApiFailure>()),
      );
      expect(api.session.hasSession, isFalse);
    });

    test('restore uses a stored session and drops an expired one', () async {
      final storage = FakeSecureStorage();
      final store = SecureTokenStore(backend: storage);
      final ended = <SessionEndReason>[];
      AuthSessionManager manager(DateTime at) => AuthSessionManager(
        store: store,
        refresh: (_) => throw UnimplementedError(),
        clock: () => at,
        onEnded: ended.add,
      );
      expect(await manager(now).restore(), isNull);
      await store.saveSession(tokens('access-1', 'refresh-1'));
      expect((await manager(now).restore())!.userId, '42');
      final later = now.add(const Duration(days: 31));
      final expired = manager(later);
      expect(await expired.restore(), isNull);
      expect(ended, [SessionEndReason.expired]);
      expect(expired.lastEndedUserId, '42');
      expect(storage.values, isEmpty);
    });

    test(
      'sign-out revokes on the server and always clears the phone',
      () async {
        for (final serverUp in [true, false]) {
          final api = connected(
            (request) => serverUp
                ? reply(200, {'success': true, 'message': 'Logged out'})
                : throw DioException.connectionError(
                    requestOptions: request,
                    reason: 'offline',
                  ),
          );
          await api.session.start(tokens('access-1', 'refresh-1'));
          await api.session.signOut(
            revoke: AuthApi(api.client, clock: () => now).logout,
          );
          final logout = api.transport.requests.single;
          expect(logout.path, '/api/auth/logout');
          expect(bearerOf(logout), 'Bearer access-1');
          expect(api.session.hasSession, isFalse);
          expect(api.storage.values, isEmpty);
          expect(api.ended, [SessionEndReason.signedOut]);
        }
      },
    );
  });

  group('tokens and storage', () {
    test('the token response is parsed strictly and never printed', () {
      final parsed = AuthTokens.fromTokenResponse(
        tokenReply('access-1', 'refresh-1'),
        now,
      );
      expect(parsed.accessExpiresAt, now.add(const Duration(seconds: 900)));
      expect(parsed.role, UserRole.traveller);
      expect('$parsed', isNot(contains('access-1')));
      expect('$parsed', isNot(contains('refresh-1')));
      for (final broken in <Map<String, Object?>>[
        {...tokenReply('a', 'r'), 'tokenType': 'Basic'},
        {...tokenReply('a', 'r'), 'accessToken': ''},
        {...tokenReply('a', 'r'), 'accessTokenExpiresIn': '900'},
        {
          ...tokenReply('a', 'r'),
          'user': {'id': '42', 'role': 'admin'},
        },
        {
          ...tokenReply('a', 'r'),
          'user': {'id': 42, 'role': 'traveller'},
        },
      ]) {
        expect(
          () => AuthTokens.fromTokenResponse(broken, now),
          throwsFormatException,
        );
      }
    });

    test('a damaged stored session is deleted, not trusted', () async {
      final storage = FakeSecureStorage()
        ..values[SecureTokenStore.sessionKey] = '{"accessToken": 1}'
        ..values[SecureTokenStore.accessTokenKey] = 'old';
      expect(await SecureTokenStore(backend: storage).readSession(), isNull);
      expect(storage.values, isEmpty);
    });
  });

  group('identifiers', () {
    String? mobile(String raw) => switch (IdentifierNormalizer.normalize(raw)) {
      MobileIdentifier(:final e164) => e164,
      _ => null,
    };

    test('Nepali mobile numbers become E.164', () {
      expect(mobile('9812345678'), '+9779812345678');
      expect(mobile('981-234 5678'), '+9779812345678');
      expect(mobile('+977 981 234 5678'), '+9779812345678');
      expect(mobile('009779812345678'), '+9779812345678');
      expect(mobile('9779812345678'), '+9779812345678');
      expect(mobile('+447911123456'), '+447911123456');
    });

    test('landlines, short numbers and junk are refused', () {
      for (final raw in ['014412345', '+977014412345', '12345', 'abc', '']) {
        expect(
          IdentifierNormalizer.normalize(raw),
          isA<InvalidIdentifier>(),
          reason: raw,
        );
      }
    });

    test('emails are trimmed and lower-cased', () {
      expect(
        (IdentifierNormalizer.normalize(
          '  Person@Example.ORG ',
        ) as EmailIdentifier).email,
        'person@example.org',
      );
      expect(
        IdentifierNormalizer.normalize('no at sign@'),
        isA<InvalidIdentifier>(),
      );
    });
  });
}
