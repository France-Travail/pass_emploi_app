import 'dart:convert';

String profileToken({
  Object? profile,
  String? legacyStructure,
  String userId = 'id',
  int expiresAt = 0,
}) {
  final claims = {
    'userId': userId,
    'given_name': 'Camille',
    'iat': 0,
    'exp': expiresAt,
    'userProfile': ?profile,
    'userStructure': ?legacyStructure,
  };
  return 'header.${base64Url.encode(utf8.encode(jsonEncode(claims)))}.signature';
}
