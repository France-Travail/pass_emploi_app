import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';

class ActionPlanHelpRepository {
  final FlutterSecureStorage _preferences;
  final ActionPlanRepository _plans;
  final Crashlytics? _crashlytics;

  ActionPlanHelpRepository(this._preferences, this._plans, [this._crashlytics]);

  String _firstCheckKey(User owner) {
    // Le gestionnaire d'erreurs du stockage peut journaliser la clé.
    final profile = '${owner.loginMode.name}_${owner.id}';
    return 'actionPlanFirstCheck_${sha256.convert(utf8.encode(profile))}';
  }

  Future<void> initializeGuestHistory(User guest, {required bool restoredSession, required String demoPlanId}) async {
    final key = _firstCheckKey(guest);
    try {
      if (await _preferences.read(key: key) != null) return;
      // L'ancien cache est commun aux profils. Seule la session restaurée peut en hériter.
      final checked = restoredSession && await _plans.hasStoredCompletedTasks(excludingPlanId: demoPlanId);
      await _preferences.write(key: key, value: checked.toString());
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkException(e, stack);
    }
  }

  Future<bool> shouldShowHelp(User owner, {required bool checked}) async {
    final key = _firstCheckKey(owner);
    try {
      if (await _preferences.read(key: key) == 'true') return false;
      if (checked) await _preferences.write(key: key, value: 'true');
    } catch (e, stack) {
      _crashlytics?.recordNonNetworkException(e, stack);
    }
    return !checked;
  }

  Future<void> clearFirstCheck(User owner) => _preferences.delete(key: _firstCheckKey(owner));
}
