import 'dart:convert';

/// Trích xuất thời điểm hết hạn `exp` (UTC) từ chuỗi JWT; trả `null` nếu không phải JWT hợp lệ.
DateTime? extractJwtExpiry(String token) {
  if (token.isEmpty) return null;
  final parts = token.split('.');
  if (parts.length != 3 || parts[1].isEmpty) return null;

  try {
    final normalized = base64Url.normalize(parts[1]);
    final payloadJson = utf8.decode(base64Url.decode(normalized));
    final decoded = jsonDecode(payloadJson);
    if (decoded is! Map<String, dynamic>) return null;

    final exp = decoded['exp'];
    if (exp is! num || !exp.isFinite) return null;

    return DateTime.fromMillisecondsSinceEpoch(
      (exp * 1000).round(),
      isUtc: true,
    );
  } catch (_) {
    return null;
  }
}

/// Kiểm tra JWT Access Token đã hết hạn hoặc nằm trong khoảng đệm [leeway].
/// Chuỗi không phải JWT hợp lệ (hoặc thiếu `exp`) trả `false` để fallback qua server 401.
bool isJwtExpiredOrExpiring(
  String token, {
  Duration leeway = const Duration(seconds: 30),
  DateTime? now,
}) {
  final expiry = extractJwtExpiry(token);
  if (expiry == null) return false;
  final threshold = (now ?? DateTime.now()).toUtc().add(leeway);
  return !threshold.isBefore(expiry);
}
