import 'package:flutter/foundation.dart';

import '../models/admin_session_model.dart';
import 'admin_refresh_lock.dart';
import 'auth_api_service.dart';
import 'auth_storage_service.dart';

typedef AdminRefreshLockRunner = Future<T> Function<T>(
  Future<T> Function() action,
);

class AdminSessionCoordinator {
  final AuthStorageService storage;
  final AuthApiService authApi;
  final AdminRefreshLockRunner _withLock;
  final ValueChanged<AdminSessionModel>? onSessionUpdated;
  Future<String?>? _pendingRefresh;

  AdminSessionCoordinator({
    required this.storage,
    required this.authApi,
    AdminRefreshLockRunner? lockRunner,
    this.onSessionUpdated,
  }) : _withLock = lockRunner ?? withAdminRefreshLock;

  void _notifySessionUpdated(
    AdminSessionModel session,
    ValueChanged<AdminSessionModel>? callOverride,
  ) {
    (callOverride ?? onSessionUpdated)?.call(session);
  }

  Future<String?> refreshAccessToken({
    required String? sentAccessToken,
    VoidCallback? onSessionExpired,
    ValueChanged<AdminSessionModel>? onSessionUpdated,
  }) async {
    final current = await storage.getSession();
    if (current == null) return null;
    if (sentAccessToken != null &&
        current.accessToken.isNotEmpty &&
        current.accessToken != sentAccessToken) {
      _notifySessionUpdated(current, onSessionUpdated);
      return current.accessToken;
    }

    final pending = _pendingRefresh;
    if (pending != null) return pending;

    final task = _performRefresh(
      sentAccessToken,
      onSessionExpired,
      onSessionUpdated,
    );
    _pendingRefresh = task;
    try {
      return await task;
    } finally {
      _pendingRefresh = null;
    }
  }

  Future<String?> _performRefresh(
    String? sentAccessToken,
    VoidCallback? onSessionExpired,
    ValueChanged<AdminSessionModel>? onSessionUpdated,
  ) async {
    return _withLock(() async {
        final latest = await storage.getSession();
        if (latest == null) return null;
        if (sentAccessToken != null &&
            latest.accessToken.isNotEmpty &&
            latest.accessToken != sentAccessToken) {
          _notifySessionUpdated(latest, onSessionUpdated);
          return latest.accessToken;
        }
        if (latest.refreshToken.isEmpty) {
          await _expireIfCurrent(latest.refreshToken, onSessionExpired);
          return null;
        }

        final startVersion = storage.sessionVersion;
        try {
          final tokens = await authApi.refreshToken(
            refreshToken: latest.refreshToken,
          );
          final accessToken = tokens['access_token'] ?? '';
          final refreshToken = tokens['refresh_token'] ?? '';
          if (accessToken.isEmpty || refreshToken.isEmpty) return null;

          final saved = await storage.updateTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expectedVersion: startVersion,
            expectedRefreshToken: latest.refreshToken,
          );
          if (saved) {
            _notifySessionUpdated(
              latest.copyWith(
                accessToken: accessToken,
                refreshToken: refreshToken,
              ),
              onSessionUpdated,
            );
            return accessToken;
          }
          final newer = await storage.getSession();
          if (newer != null) {
            _notifySessionUpdated(newer, onSessionUpdated);
          }
          return newer?.accessToken;
        } on AuthApiException catch (error) {
          final newer = await storage.getSession();
          if (newer != null && newer.refreshToken != latest.refreshToken) {
            await authApi.getMe(accessToken: newer.accessToken);
            _notifySessionUpdated(newer, onSessionUpdated);
            return newer.accessToken;
          }
          if (error.isTerminalAuthError) {
            await _expireIfCurrent(
              latest.refreshToken,
              onSessionExpired,
              expectedVersion: startVersion,
            );
            return null;
          }
          rethrow;
        }
    });
  }

  Future<void> _expireIfCurrent(
    String refreshToken,
    VoidCallback? onSessionExpired, {
    int? expectedVersion,
  }) async {
    final cleared = await storage.clearSessionIfRefreshToken(
      refreshToken,
      expectedVersion: expectedVersion,
    );
    if (cleared) onSessionExpired?.call();
  }
}
