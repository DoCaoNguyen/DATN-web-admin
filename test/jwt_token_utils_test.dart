import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/features/auth/data/jwt_token_utils.dart';

String _buildJwt(Map<String, dynamic> payload) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
  final body = base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
  return '$header.$body.signature';
}

void main() {
  group('jwt_token_utils', () {
    final now = DateTime.utc(2026, 11, 18, 12, 0, 0);

    test('token còn hạn xa ngoài leeway trả false', () {
      final expSeconds = now.add(const Duration(minutes: 10)).millisecondsSinceEpoch ~/ 1000;
      final token = _buildJwt({'user_id': 'admin-1', 'exp': expSeconds});

      expect(extractJwtExpiry(token), DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000, isUtc: true));
      expect(isJwtExpiredOrExpiring(token, now: now), isFalse);
    });

    test('token sắp hết hạn trong leeway 30s (bao gồm mốc biên) trả true', () {
      final exactBoundary = now.add(const Duration(seconds: 30)).millisecondsSinceEpoch ~/ 1000;
      final insideLeeway = now.add(const Duration(seconds: 15)).millisecondsSinceEpoch ~/ 1000;

      expect(isJwtExpiredOrExpiring(_buildJwt({'exp': exactBoundary}), now: now), isTrue);
      expect(isJwtExpiredOrExpiring(_buildJwt({'exp': insideLeeway}), now: now), isTrue);
    });

    test('token đã hết hạn trong quá khứ trả true', () {
      final expired = now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000;
      expect(isJwtExpiredOrExpiring(_buildJwt({'exp': expired}), now: now), isTrue);
    });

    test('chuỗi không phải JWT hoặc thiếu exp trả null / false an toàn', () {
      expect(extractJwtExpiry(''), isNull);
      expect(extractJwtExpiry('expired_access_token'), isNull);
      expect(extractJwtExpiry('not.valid-base64!.sig'), isNull);
      expect(isJwtExpiredOrExpiring(''), isFalse);
      expect(isJwtExpiredOrExpiring('expired_access_token', now: now), isFalse);
      expect(isJwtExpiredOrExpiring(_buildJwt({'user_id': 'admin-1'}), now: now), isFalse);
      expect(isJwtExpiredOrExpiring(_buildJwt({'exp': 'not-a-number'}), now: now), isFalse);
    });
  });
}
