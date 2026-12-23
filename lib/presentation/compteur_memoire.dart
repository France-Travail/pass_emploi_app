import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CompteurMemoire {
  const CompteurMemoire(this.profil);
  final String profil;
  static const _stockage = FlutterSecureStorage();
  String get _cleHeures => 'compteur_heures_$profil';
  String get _cleFete => 'compteur_fete_$profil';

  Future<(double, double)?> lire(String semaine) async {
    try {
      final valeurs = (await _stockage.read(key: _cleHeures))?.split(';');
      if (valeurs == null || valeurs.length != 3 || valeurs.first != semaine) return null;
      return (double.parse(valeurs[1]), double.parse(valeurs[2]));
    } catch (_) {
      return null;
    }
  }

  void retenir(String semaine, (double, double) heures) {
    unawaited(_stockage.write(key: _cleHeures, value: '$semaine;${heures.$1};${heures.$2}').catchError((Object _) {}));
  }

  Future<bool> premiereFeteDeLaSemaine(String semaine) async {
    try {
      if (await _stockage.read(key: _cleFete) == semaine) return false;
      await _stockage.write(key: _cleFete, value: semaine);
    } catch (_) {
      // La célébration reste disponible si le stockage est indisponible.
    }
    return true;
  }
}
