// Textes du POC « offres d'emploi » (branche poc, app 1jeune1solution, tutoiement).
class PocOffresEmploiStrings {
  // Carte
  static const String publieeAujourdhui = "Publiée aujourd’hui";
  static const String publieeHier = "Publiée hier";
  static String publieeIlYA(int jours) => "Publiée il y a $jours jours";
  static const String debutantAccepte = "Débutant accepté";

  // Filtres (mode démo)
  static const String trierTitre = "Trier les offres";
  static const String trierRecentes = "Les plus récentes";
  static const String trierPertinentes = "Les plus pertinentes";
  static const String trierProches = "Les plus proches";
  static const String publicationTitre = "Date de publication";
  static const String publicationToutes = "Toutes les dates";
  static String publicationDepuis(int jours) => switch (jours) {
        1 => "Depuis moins de 24 heures",
        7 => "Depuis moins d’une semaine",
        14 => "Depuis moins de 2 semaines",
        31 => "Depuis moins d’un mois",
        _ => "Depuis moins de $jours jours",
      };
  static const String sansDiplomeNiExperience = "Métiers accessibles sans diplôme et sans expérience";
  static String sansDiplomeNiExperienceA11y(bool actif) =>
      "Métiers accessibles sans diplôme et sans expérience, ${actif ? 'activé' : 'désactivé'}";
  static const String oui = "Oui";
  static const String non = "Non";

  // Fiche
  static String offrePubliee(String offreId, String publication) => "Offre n°$offreId, ${publication.toLowerCase()}";
  static const String conditionsTitre = "Conditions de travail";
  static const String avantages = "Avantages";
  static const String deplacements = "Déplacements";
  static const String salaire = "Salaire";
  static String postesAPourvoir(int nombre) => "$nombre postes à pourvoir";
  static const String secteur = "Secteur";
  static const String taille = "Taille";
  static const String metierTitre = "Le métier";
  static const String decouvrirMetier = "Découvrir ce métier";
  static const String testerEnImmersion = "Tester ce métier en immersion";
}
