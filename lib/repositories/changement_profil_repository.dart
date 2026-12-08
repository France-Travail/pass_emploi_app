import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';

/// Garde le changement de profil à annoncer jusqu'à ce que le jeune l'ait vu,
/// même si l'app est fermée entre le refresh et l'ouverture de l'accueil.
class ChangementProfilRepository {
  static const _key = 'changementProfilAAnnoncer';

  final FlutterSecureStorage _preferences;

  ChangementProfilRepository(this._preferences);

  Future<void> save(ChangementProfil changement) => _preferences.write(key: _key, value: changement.name);

  Future<ChangementProfil?> get() async => ChangementProfil.fromName(await _preferences.read(key: _key));

  Future<void> delete() => _preferences.delete(key: _key);
}
