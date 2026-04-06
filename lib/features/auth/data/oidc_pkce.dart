import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

String randomUrlSafeString(int numBytes) {
  final rnd = Random.secure();
  final bytes = List<int>.generate(numBytes, (_) => rnd.nextInt(256));
  return base64UrlEncode(bytes).replaceAll('=', '');
}

String codeChallengeS256(String codeVerifier) {
  final digest = sha256.convert(utf8.encode(codeVerifier));
  return base64UrlEncode(digest.bytes).replaceAll('=', '');
}
