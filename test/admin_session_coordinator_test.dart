import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/features/auth/data/admin_session_coordinator.dart';
import 'package:web_admin/features/auth/data/auth_api_service.dart';
import 'package:web_admin/features/auth/data/auth_storage_service.dart';
import 'package:web_admin/features/auth/models/admin_session_model.dart';

class _SerialRefreshLock {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() action) async {
    final previous = _tail;
    final release = Completer<void>();
    _tail = release.future;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
    }
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final adminInfo = AdminInfo(
    userId: 'admin-1',
    email: 'admin@example.com',
    fullName: 'Admin',
    role: 'ADMIN',
  );

  test('separate coordinators serialize refresh and reuse the rotated session', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'expired-access',
      refreshToken: 'old-refresh',
      adminInfo: adminInfo,
    ));
    var refreshCalls = 0;
    final client = MockClient((request) async {
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return http.Response(
        jsonEncode({
          'data': {
            'token': {
              'access_token': 'new-access',
              'refresh_token': 'new-refresh',
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final lock = _SerialRefreshLock();
    final first = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(client: client),
      lockRunner: lock.run,
    );
    final second = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(client: client),
      lockRunner: lock.run,
    );

    final tokens = await Future.wait([
      first.refreshAccessToken(sentAccessToken: 'expired-access'),
      second.refreshAccessToken(sentAccessToken: 'expired-access'),
    ]);

    expect(tokens, ['new-access', 'new-access']);
    expect(refreshCalls, 1);
    expect((await storage.getSession())?.refreshToken, 'new-refresh');
  });

  test('temporary refresh failures preserve the saved session', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'expired-access',
      refreshToken: 'valid-refresh',
      adminInfo: adminInfo,
    ));
    final client = MockClient((_) async => http.Response('{}', 503));
    final coordinator = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(client: client),
    );

    await expectLater(
      coordinator.refreshAccessToken(sentAccessToken: 'expired-access'),
      throwsA(isA<AuthApiException>().having(
        (error) => error.statusCode,
        'statusCode',
        503,
      )),
    );
    expect((await storage.getSession())?.refreshToken, 'valid-refresh');
  });

  test('network refresh failure preserves the saved session', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'expired-access', refreshToken: 'valid-refresh', adminInfo: adminInfo,
    ));
    final coordinator = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(client: MockClient((_) async {
        throw Exception('offline');
      })),
    );
    await expectLater(
      coordinator.refreshAccessToken(sentAccessToken: 'expired-access'),
      throwsA(isA<AuthApiException>().having(
        (error) => error.statusCode, 'statusCode', 0,
      )),
    );
    expect((await storage.getSession())?.refreshToken, 'valid-refresh');
  });

  test('refresh timeout preserves the saved session', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'expired-access', refreshToken: 'valid-refresh', adminInfo: adminInfo,
    ));
    final coordinator = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(
        requestTimeout: const Duration(milliseconds: 5),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return http.Response('{}', 200);
        }),
      ),
    );
    await expectLater(
      coordinator.refreshAccessToken(sentAccessToken: 'expired-access'),
      throwsA(isA<AuthApiException>().having(
        (error) => error.statusCode, 'statusCode', 0,
      )),
    );
    expect((await storage.getSession())?.refreshToken, 'valid-refresh');
  });

  test('terminal refresh failure clears only the session token that was rejected', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'expired-access',
      refreshToken: 'revoked-refresh',
      adminInfo: adminInfo,
    ));
    final client = MockClient((_) async => http.Response(
          jsonEncode({'message': 'Session revoked'}),
          401,
          headers: {'content-type': 'application/json'},
        ));
    var expiredCallbackCount = 0;
    final coordinator = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(client: client),
    );

    final token = await coordinator.refreshAccessToken(
      sentAccessToken: 'expired-access',
      onSessionExpired: () => expiredCallbackCount++,
    );

    expect(token, isNull);
    expect(await storage.getSession(), isNull);
    expect(expiredCallbackCount, 1);
  });

  test('late 401 validates and keeps a session rotated by another tab', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'old-access', refreshToken: 'old-refresh', adminInfo: adminInfo,
    ));
    final entered = Completer<void>();
    final release = Completer<void>();
    var validations = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/refresh-token')) {
        entered.complete();
        await release.future;
        return http.Response(jsonEncode({'message': 'Replaced'}), 401);
      }
      validations++;
      expect(request.headers['Authorization'], 'Bearer new-access');
      return http.Response(jsonEncode({'data': {'admin_info': {
        'user_id': 'admin-1', 'email': 'admin@example.com',
        'full_name': 'Admin', 'role': 'ADMIN',
      }}}), 200);
    });
    final coordinator = AdminSessionCoordinator(
      storage: storage, authApi: AuthApiService(client: client),
    );
    final pending = coordinator.refreshAccessToken(sentAccessToken: 'old-access');
    await entered.future;
    await storage.saveSession(AdminSessionModel(
      accessToken: 'new-access', refreshToken: 'new-refresh', adminInfo: adminInfo,
    ));
    release.complete();
    expect(await pending, 'new-access');
    expect(validations, 1);
    expect((await storage.getSession())?.refreshToken, 'new-refresh');
  });

  test('logout during refresh prevents the late response from restoring a session', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'old-access', refreshToken: 'old-refresh', adminInfo: adminInfo,
    ));
    final entered = Completer<void>();
    final release = Completer<void>();
    final client = MockClient((_) async {
      entered.complete();
      await release.future;
      return http.Response(jsonEncode({'data': {'token': {
        'access_token': 'late-access', 'refresh_token': 'late-refresh',
      }}}), 200);
    });
    AdminSessionModel? notifiedSession;
    final coordinator = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(client: client),
      onSessionUpdated: (session) => notifiedSession = session,
    );
    final pending = coordinator.refreshAccessToken(sentAccessToken: 'old-access');
    await entered.future;
    await storage.clearSession();
    release.complete();
    expect(await pending, isNull);
    expect(await storage.getSession(), isNull);
    expect(notifiedSession, isNull);
  });

  test('onSessionUpdated receives the rotated session after refresh and on late adoption', () async {
    final storage = AuthStorageService();
    await storage.saveSession(AdminSessionModel(
      accessToken: 'expired-access',
      refreshToken: 'old-refresh',
      adminInfo: adminInfo,
    ));
    final updatedSessions = <AdminSessionModel>[];
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/refresh-token')) {
        return http.Response(
          jsonEncode({
            'data': {
              'token': {
                'access_token': 'rotated-access',
                'refresh_token': 'rotated-refresh',
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });
    final coordinator = AdminSessionCoordinator(
      storage: storage,
      authApi: AuthApiService(client: client),
      onSessionUpdated: updatedSessions.add,
    );

    final token = await coordinator.refreshAccessToken(
      sentAccessToken: 'expired-access',
    );
    expect(token, 'rotated-access');
    expect(updatedSessions, hasLength(1));
    expect(updatedSessions.single.accessToken, 'rotated-access');
    expect(updatedSessions.single.refreshToken, 'rotated-refresh');

    // Late 401 with an older sentAccessToken adopts newer session and notifies caller.
    await coordinator.refreshAccessToken(sentAccessToken: 'expired-access');
    expect(updatedSessions, hasLength(2));
    expect(updatedSessions.last.refreshToken, 'rotated-refresh');
  });
}
