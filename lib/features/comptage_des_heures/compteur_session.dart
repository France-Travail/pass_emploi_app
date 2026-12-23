import 'dart:async';

import 'package:clock/clock.dart';
import 'package:pass_emploi_app/models/comptage_des_heures.dart';
import 'package:pass_emploi_app/repositories/compteur_repository.dart';

class CompteurSession {
  CompteurSession(this._repository) : _semaine = semaineCompteur(clock.now());

  final String _semaine;

  final CompteurRepository? _repository;
  bool _active = true;
  bool _pret = false;
  late (double, double) _heures;

  Future<(double, double)?> ouvrir((double, double) heures) async {
    _heures = heures;
    final precedent = await _repository?.lire(_semaine);
    if (_active && precedent != _heures) unawaited(_repository?.retenir(_semaine, _heures));
    _pret = true;
    return precedent;
  }

  void actualiser((double, double) heures) {
    _heures = heures;
    if (_pret) unawaited(_repository?.retenir(_semaine, heures));
  }

  Future<bool> premiereFeteDeLaSemaine() async {
    final repository = _repository;
    if (repository == null) return true;
    final derniereFete = await repository.derniereFete();
    if (derniereFete == _semaine || !_active || semaineCompteur(clock.now()) != _semaine) return false;
    await repository.retenirFete(_semaine);
    return true;
  }

  void fermer() => _active = false;
}
