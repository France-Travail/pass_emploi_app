import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// POC : la suggestion choisie sur « C'est prêt » (« Par laquelle tu commences ? »).
/// - En arrivant du questionnaire, l'accueil déplie son objectif, la fait défiler à l'écran et y place le lecteur
///   d'écran : une seule fois.
/// - Elle porte l'encart « Ta première suggestion » (maquette « Action · piste choisie ») jusqu'à ce que le jeune la
///   coche ou la supprime, même après la fermeture de l'app (choix de Steph, 03/12/2026) : son identifiant est gardé
///   sur le téléphone, jamais envoyé ailleurs. En mode démo, rien n'est écrit sur le téléphone.
class PocSuggestionChoisie extends ValueNotifier<String?> {
  PocSuggestionChoisie._() : super(null);

  static final instance = PocSuggestionChoisie._();

  static const _cle = 'poc_onboarding_premiere_suggestion';

  FlutterSecureStorage? _stockage;
  bool Function() _modeDemo = _jamais;
  String? _arriveeAMontrer;

  static bool _jamais() => false;

  /// Au démarrage de l'app : relit la suggestion gardée sur le téléphone.
  Future<void> utiliser(FlutterSecureStorage stockage, {required bool Function() modeDemo}) async {
    _stockage = stockage;
    _modeDemo = modeDemo;
    try {
      final gardee = await stockage.read(key: _cle);
      // Un choix fait pendant la lecture l'emporte.
      if (value == null && gardee != null && gardee.isNotEmpty) value = gardee;
    } catch (_) {
      // Stockage illisible : pas d'encart.
    }
  }

  /// « Commencer par cette suggestion ».
  void choisir(String? actionId) {
    _arriveeAMontrer = actionId;
    value = actionId;
    _garder(actionId);
  }

  /// La suggestion à montrer en arrivant du questionnaire, si elle fait partie de [actionIds] : une seule fois.
  String? arriveeSiPresente(Iterable<String> actionIds) {
    final id = _arriveeAMontrer;
    if (id == null || !actionIds.contains(id)) return null;
    _arriveeAMontrer = null;
    return id;
  }

  /// Cochée ou supprimée : elle redevient une suggestion comme les autres.
  void oublier(String actionId) {
    if (value != actionId) return;
    _arriveeAMontrer = null;
    value = null;
    _garder(null);
  }

  @visibleForTesting
  void reinitialiser() {
    _stockage = null;
    _modeDemo = _jamais;
    _arriveeAMontrer = null;
    value = null;
  }

  void _garder(String? actionId) {
    final stockage = _stockage;
    if (stockage == null || _modeDemo()) return;
    final ecriture = actionId == null ? stockage.delete(key: _cle) : stockage.write(key: _cle, value: actionId);
    unawaited(ecriture.catchError((Object _) {}));
  }
}
