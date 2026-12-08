import 'package:pass_emploi_app/models/changement_profil.dart';

/// Textes de l'annonce d'un changement de profil (maquettes C1b et C2b).
class ChangementProfilTextes {
  final String titreBandeau;
  final String descriptionBandeau;
  final String etiquette;
  final String situation;
  final List<String> changements;
  final bool afficherAgenda;

  static const lienCeQuiChange = "Ce qui change pour toi";
  static const titrePage = "Ta situation";
  static const titreChangements = "Ce qui change pour toi";
  static const voirMonAgenda = "Voir mon agenda";

  const ChangementProfilTextes._({
    required this.titreBandeau,
    required this.descriptionBandeau,
    required this.etiquette,
    required this.situation,
    required this.changements,
    required this.afficherAgenda,
  });

  factory ChangementProfilTextes.de(ChangementProfil changement) {
    return switch (changement) {
      ChangementProfil.devenuDemandeurEmploi => const ChangementProfilTextes._(
        titreBandeau: "Tu es inscrit à France Travail",
        descriptionBandeau:
            "Tu as maintenant l’onglet Agenda. Tu y trouves tes démarches et tes rendez-vous France Travail.",
        etiquette: "Demandeur d’emploi",
        situation: "Tu es inscrit comme demandeur d’emploi à France Travail.",
        changements: [
          "L’onglet Agenda apparaît en bas de l’écran.",
          "Tu y trouves tes démarches et tes rendez-vous France Travail.",
          "Quand tu coches une étape de ton plan d’action, elle devient une démarche France Travail.",
        ],
        afficherAgenda: true,
      ),
      ChangementProfil.devenuEspaceCandidat => const ChangementProfilTextes._(
        titreBandeau: "Tu n’es plus inscrit comme demandeur d’emploi",
        descriptionBandeau: "Tes démarches et tes rendez-vous France Travail ne sont plus dans l’application.",
        etiquette: "Espace candidat France Travail",
        situation: "Tu as un compte France Travail, sans inscription comme demandeur d’emploi.",
        changements: [
          "L’onglet Agenda disparaît. Tu ne vois plus tes démarches et tes rendez-vous France Travail.",
          "Tu gardes ton plan d’action et tes offres.",
          "Les étapes que tu coches restent dans ton plan. Elles ne sont plus envoyées à France Travail.",
          "Pour retrouver ton agenda, inscris-toi comme demandeur d’emploi sur francetravail.fr.",
        ],
        afficherAgenda: false,
      ),
    };
  }
}
