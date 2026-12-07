import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/admin_session_model.dart';
import 'session_storage_backend.dart';

class AuthStorageService {
  static const String _sessionKey = 'admin_session_data';
  static const List<String> _legacyLocalKeys = <String>[
    'flutter.admin_session_data',
    'admin_session_data',
  ];

  final SharedPreferences? prefs;
  final SessionStorageBackend? _sessionBackend;
  int _sessionVersion = 0;

  AuthStorageService({
    this.prefs,
    SessionStorageBackend? sessionBackend,
  }) : _sessionBackend = prefs != null
           ? null
           : (sessionBackend ?? createPlatformSessionStorageBackend());

  /// Phiên bản của phiên làm việc hiện tại trong bộ nhớ (dùng chống hồi sinh phiên sau Logout)
  int get sessionVersion => _sessionVersion;

  /// Tăng số hiệu phiên bản phiên khi bắt đầu phiên mới
  int startSession() {
    _sessionVersion++;
    return _sessionVersion;
  }

  /// Hủy hiệu lực phiên hiện tại (tăng version để chặn các request refresh trễ)
  void invalidateSession() {
    _sessionVersion++;
  }

  Future<SharedPreferences> _getPrefs() async {
    return prefs ?? await SharedPreferences.getInstance();
  }

  /// Lưu toàn bộ thông tin phiên làm việc của Quản trị viên
  Future<bool> saveSession(AdminSessionModel session, {int? expectedVersion}) async {
    if (expectedVersion != null && expectedVersion != _sessionVersion) {
      return false;
    }
    final jsonStr = jsonEncode(session.toJson());
    final backend = _sessionBackend;
    if (backend != null) {
      backend.write(_sessionKey, jsonStr);
      backend.clearLegacyLocalKeys(_legacyLocalKeys);
      return true;
    }
    final prefs = await _getPrefs();
    await prefs.setString(_sessionKey, jsonStr);
    return true;
  }

  /// Cập nhật cặp Access Token và Refresh Token mới vào phiên hiện tại
  Future<bool> updateTokens({
    required String accessToken,
    required String refreshToken,
    int? expectedVersion,
    String? expectedRefreshToken,
  }) async {
    if (expectedVersion != null && expectedVersion != _sessionVersion) {
      return false;
    }
    final currentSession = await getSession();
    if (currentSession == null) {
      return false;
    }
    if (expectedRefreshToken != null &&
        currentSession.refreshToken != expectedRefreshToken) {
      return false;
    }
    final updatedSession = currentSession.copyWith(
      accessToken: accessToken,
      refreshToken: refreshToken.isNotEmpty ? refreshToken : currentSession.refreshToken,
    );
    return saveSession(updatedSession, expectedVersion: expectedVersion);
  }

  Future<bool> clearSessionIfRefreshToken(
    String expectedRefreshToken, {
    int? expectedVersion,
  }) async {
    if (expectedVersion != null && expectedVersion != _sessionVersion) {
      return false;
    }
    final currentSession = await getSession();
    if (currentSession == null ||
        currentSession.refreshToken != expectedRefreshToken) {
      return false;
    }
    await clearSession();
    return true;
  }

  /// Đọc phiên làm việc từ bộ nhớ phiên (sessionStorage trên Web hoặc prefs khi test)
  Future<AdminSessionModel?> getSession() async {
    try {
      final String? jsonStr;
      final backend = _sessionBackend;
      if (backend != null) {
        backend.clearLegacyLocalKeys(_legacyLocalKeys);
        jsonStr = backend.read(_sessionKey);
      } else {
        final prefs = await _getPrefs();
        await prefs.reload();
        jsonStr = prefs.getString(_sessionKey);
      }
      if (jsonStr == null || jsonStr.isEmpty) {
        return null;
      }
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      final session = AdminSessionModel.fromJson(data);
      if (session.accessToken.isEmpty) {
        return null;
      }
      return session;
    } catch (_) {
      await clearSession();
      return null;
    }
  }

  /// Xóa phiên làm việc khi đăng xuất
  Future<void> clearSession() async {
    invalidateSession();
    try {
      final backend = _sessionBackend;
      if (backend != null) {
        backend.remove(_sessionKey);
        backend.clearLegacyLocalKeys(_legacyLocalKeys);
        return;
      }
      final prefs = await _getPrefs();
      await prefs.remove(_sessionKey);
    } catch (_) {}
  }
}
