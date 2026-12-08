import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';
import 'package:pass_emploi_app/models/login_mode.dart';

/// Le profil porté par l'id token a changé au refresh, sans reconnexion.
class ProfilModifieAction {
  final LoginMode loginMode;
  final Accompagnement accompagnementAvant;
  final Accompagnement accompagnement;

  ProfilModifieAction({required this.loginMode, required this.accompagnementAvant, required this.accompagnement});
}

class ChangementProfilAAnnoncerAction {
  final ChangementProfil changement;

  ChangementProfilAAnnoncerAction(this.changement);
}

class ChangementProfilVuAction {}
