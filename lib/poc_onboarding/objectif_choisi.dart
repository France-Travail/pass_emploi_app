import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// POC : l'objectif ou le frein choisi sur « C'est prêt » (« Par quoi tu commences ? », maquettes 420:2270 et
/// 420:2336 du 08/12/2026). En arrivant sur l'accueil, il s'ouvre à sa place dans le plan (l'ordre du plan ne change
/// pas, choix de Steph), l'écran défile jusqu'à lui et le lecteur d'écran s'y place : une seule fois. Rien n'est gardé
/// sur le téléphone.
class PocObjectifChoisi {
  PocObjectifChoisi._();

  static final instance = PocObjectifChoisi._();

  /// Clé de la version du 03/12/2026, qui gardait sur le téléphone la suggestion choisie (encart « Ta première
  /// suggestion »).
  static const _cleDeLAncienneVersion = 'poc_onboarding_premiere_suggestion';

  String? _objectifAOuvrir;

  /// « Commencer par cet objectif ».
  void choisir(String? objectifId) => _objectifAOuvrir = objectifId;

  /// Vrai pour l'objectif choisi, à son premier affichage sur l'accueil seulement.
  bool ouvrirALArrivee(String objectifId) {
    if (_objectifAOuvrir == null || _objectifAOuvrir != objectifId) return false;
    _objectifAOuvrir = null;
    return true;
  }

  /// Au démarrage de l'app : efface la suggestion que l'ancienne version avait gardée sur le téléphone.
  static Future<void> effacerLAncienneVersion(FlutterSecureStorage stockage) async {
    try {
      await stockage.delete(key: _cleDeLAncienneVersion);
    } catch (_) {
      // Stockage illisible : rien à effacer.
    }
  }

  @visibleForTesting
  void reinitialiser() => _objectifAOuvrir = null;
}
