import 'dart:convert';

/// Best-effort JWT `exp` read (no signature verification).
DateTime? jwtExpiryUtc(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
    final map = jsonDecode(payload) as Map<String, dynamic>;
    final exp = map['exp'];
    if (exp is int) {
      return DateTime.fromMillisecondsSinceEpoch(exp * 1000, isUtc: true);
    }
    return null;
  } catch (_) {
    return null;
  }
}

bool accessTokenLooksValid(String token, {Duration skew = const Duration(seconds: 60)}) {
  final exp = jwtExpiryUtc(token);
  if (exp == null) return true;
  return DateTime.now().toUtc().isBefore(exp.subtract(skew));
}
