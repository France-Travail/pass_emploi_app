import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CompteurRepository {
  const CompteurRepository(this._profil, [this._stockage = const FlutterSecureStorage()]);

  final String _profil;
  final FlutterSecureStorage _stockage;
  String get _cleHeures => 'compteur_heures_$_profil';
  String get _cleFete => 'compteur_fete_$_profil';

  Future<(double, double)?> lire(String semaine) async {
    try {
      final valeurs = (await _stockage.read(key: _cleHeures))?.split(';');
      if (valeurs == null || valeurs.length != 3 || valeurs.first != semaine) return null;
      final realisees = double.parse(valeurs[1]);
      final validees = double.parse(valeurs[2]);
      if (!realisees.isFinite || !validees.isFinite) return null;
      return (realisees, validees);
    } catch (_) {
      return null;
    }
  }

  Future<void> retenir(String semaine, (double, double) heures) {
    return _ecrire(_cleHeures, '$semaine;${heures.$1};${heures.$2}');
  }

  Future<String?> derniereFete() async {
    try {
      return await _stockage.read(key: _cleFete);
    } catch (_) {
      return null;
    }
  }

  Future<void> retenirFete(String semaine) => _ecrire(_cleFete, semaine);

  Future<void> _ecrire(String cle, String valeur) async {
    try {
      await _stockage.write(key: cle, value: valeur);
    } catch (_) {
      // Un stockage indisponible ne doit pas empêcher l’animation.
    }
  }
}
