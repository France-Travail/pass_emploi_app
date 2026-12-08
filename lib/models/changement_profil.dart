import 'package:pass_emploi_app/models/accompagnement.dart';

/// Changement de dispositif d'un jeune France Travail non accompagné, détecté
/// au refresh de token : il est annoncé une seule fois sur l'accueil.
enum ChangementProfil {
  /// Cas 1 : espace candidat → demandeur d'emploi
  devenuDemandeurEmploi,

  /// Cas 2 : demandeur d'emploi → espace candidat
  devenuEspaceCandidat;

  static ChangementProfil? entre(Accompagnement avant, Accompagnement apres) {
    if (avant == Accompagnement.ftEspaceCandidat && apres == Accompagnement.ftDemandeurDEmploi) {
      return ChangementProfil.devenuDemandeurEmploi;
    }
    if (avant == Accompagnement.ftDemandeurDEmploi && apres == Accompagnement.ftEspaceCandidat) {
      return ChangementProfil.devenuEspaceCandidat;
    }
    return null;
  }

  static ChangementProfil? fromName(String? name) {
    for (final changement in ChangementProfil.values) {
      if (changement.name == name) return changement;
    }
    return null;
  }
}
