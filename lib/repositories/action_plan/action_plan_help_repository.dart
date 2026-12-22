import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:synchronized/synchronized.dart';

class ActionPlanHelpRepository {
  final Lock _lock = Lock();
  final Set<String> _pendingChecks = {};
  final FlutterSecureStorage _preferences;
  final ActionPlanRepository _plans;
  final Crashlytics? _crashlytics;

  ActionPlanHelpRepository(this._preferences, this._plans, [this._crashlytics]);

  String _firstCheckKey(User owner) {
    // Le gestionnaire d'erreurs du stockage peut journaliser la clé.
    final profile = '${owner.loginMode.name}_${owner.id}';
    return 'actionPlanFirstCheck_${sha256.convert(utf8.encode(profile))}';
  }

  Future<void> initializeGuestHistory(User guest, {required bool restoredSession, required String demoPlanId}) {
    return _lock.synchronized(() async {
      final key = _firstCheckKey(guest);
      try {
        if (await _preferences.read(key: key) != null) return;
        // L’ancien cache est commun aux profils. Seule la session restaurée peut en hériter.
        final checked = restoredSession && await _plans.hasStoredCompletedTasks(excludingPlanId: demoPlanId);
        if (checked) _pendingChecks.add(key);
        await _saveHistory(key);
      } catch (e, stack) {
        _crashlytics?.recordNonNetworkException(e, stack);
      }
    });
  }

  Future<bool> shouldShowHelp(User owner, {required bool checked}) {
    return _lock.synchronized(() async {
      final key = _firstCheckKey(owner);
      if (checked) _pendingChecks.add(key);
      try {
        if (await _preferences.read(key: key) == 'true') {
          _pendingChecks.remove(key);
          return false;
        }
        if (!_pendingChecks.contains(key)) return true;
        await _saveHistory(key);
        return false;
      } catch (e, stack) {
        _crashlytics?.recordNonNetworkException(e, stack);
        return !_pendingChecks.contains(key);
      }
    });
  }

  Future<void> _saveHistory(String key) async {
    await _preferences.write(key: key, value: _pendingChecks.contains(key).toString());
    _pendingChecks.remove(key);
  }

  Future<void> clearFirstCheck(User owner) {
    return _lock.synchronized(() async {
      final key = _firstCheckKey(owner);
      _pendingChecks.remove(key);
      await _preferences.delete(key: key);
    });
  }
}
