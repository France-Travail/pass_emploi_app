import 'package:clock/clock.dart';
import 'package:pass_emploi_app/models/comptage_des_heures.dart';

class ComptageDesHeuresRequestAction {}

class ComptageDesHeuresLoadingAction {}

class ComptageDesHeuresSuccessAction {
  final ComptageDesHeures comptageDesHeures;

  final String semaine;

  ComptageDesHeuresSuccessAction(this.comptageDesHeures) : semaine = semaineCompteur(clock.now());
}

class ComptageDesHeuresProgressAction {}

class ComptageDesHeuresFailureAction {}
