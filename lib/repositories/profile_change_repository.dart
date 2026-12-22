import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:synchronized/synchronized.dart';

class ProfileChangeRepository {
  final FlutterSecureStorage _storage;
  final Lock _lock = Lock();

  ProfileChangeRepository(this._storage);

  String _key(User user) => 'pendingProfileChange_${sha256.convert(utf8.encode(user.id))}';

  Future<bool> hasPendingChange(User user) {
    return _guard(false, () async {
      final status = await _storage.read(key: _key(user));
      if (status == null) return false;
      if (status == user.accompagnement.name) return true;
      await _storage.delete(key: _key(user));
      return false;
    });
  }

  Future<void> save(User user) {
    return _guard<void>(null, () => _storage.write(key: _key(user), value: user.accompagnement.name));
  }

  Future<void> clear(User user) {
    return _guard<void>(null, () => _storage.delete(key: _key(user)));
  }

  Future<T> _guard<T>(T fallback, Future<T> Function() operation) async {
    try {
      return await _lock.synchronized(operation);
    } on Object {
      // Le décorateur du stockage journalise l'erreur. Le profil actif reste celui du token.
      return fallback;
    }
  }
}
