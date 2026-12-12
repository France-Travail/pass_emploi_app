// Textes du POC « événements France Travail » (branche poc, app 1jeune1solution, tutoiement).
class PocEvenementsStrings {
  // Onglets
  static const String ongletPresDeMoi = "Près de moi";
  static const String ongletADistance = "À distance";

  // Carte
  static const String enLigne = "En ligne";
  static const String enPresentielEtEnLigne = "En présentiel et en ligne";
  static String enLigneOrganiseA(String lieu) => "En ligne · organisé à $lieu";
  static const String etiquetteJeunes = "Jeunes";
  static const String etiquette1jeune1solution = "1 jeune 1 solution";
  static const String complet = "Complet · liste d’attente";
  static String plusQue(int places) => places == 1 ? "Plus qu’une place" : "Plus que $places places";
  static const String plusieursHoraires = "Plusieurs horaires";

  // Fiche
  static const String inscriptionTitre = "Inscription";
  static String placesPresentiel(int places) =>
      places <= 1 ? "$places place restante en présentiel" : "$places places restantes en présentiel";
  static String placesEnLigne(int places) =>
      places <= 1 ? "$places place restante en ligne" : "$places places restantes en ligne";
  static const String completListeAttente = "Complet : tu peux encore t’inscrire sur liste d’attente.";
  static const String inscriptionCompteFranceTravail =
      "Pour t’inscrire, il faut un compte France Travail : « Je m’inscris » ouvre le site Mes événements emploi.";
  static const String horairesTitre = "Horaires";
  static const String horairesExplication = "Tu choisis ton créneau au moment de l’inscription.";
  static String sessionPlaces(int? places) => switch (places) {
    null => "",
    0 => " · complet",
    1 => " · 1 place",
    _ => " · $places places",
  };
  static const String deroulementTitre = "Déroulement";
  static const String pourQuiTitre = "Pour qui ?";
  static const String pourquoiTitre = "Pourquoi y aller ?";
  static const String entreprisesTitre = "Entreprises présentes";
  static const String voirLeSite = "Voir le site";
  static String voirLeSiteA11y(String entreprise) => "Voir le site de $entreprise";
  static const String offresTitre = "Offres à pourvoir";
  static String offreA11y(String titre, String? entreprise) =>
      entreprise == null ? "Voir l’offre $titre" : "Voir l’offre $titre, chez $entreprise";
  static const String organiseParTitre = "Organisé par";
  static String organiseA(String lieu) => "Organisé à $lieu";
  static const String itineraire = "Voir l’itinéraire";
  static String itineraireA11y(String lieu) => "Voir l’itinéraire vers $lieu";

  // Onglet « À distance »
  static const String aDistanceIntro =
      "Des événements en ligne, partout en France. Certains sont réservés aux habitants d’un territoire : "
      "regarde où ils sont organisés.";
  static String aDistanceNombre(int nombre) => switch (nombre) {
    0 => "Aucun événement à distance",
    1 => "1 événement à distance",
    _ => "$nombre événements à distance",
  };
  static const String aDistanceVide = "Aucun événement à distance avec ces filtres.";
  static const String aDistanceErreur = "Les événements à distance n’ont pas pu être chargés.";
  static const String reessayer = "Réessayer";
  static String filtrer(int nombre) => nombre == 0 ? "Filtrer" : "Filtrer ($nombre)";
  static const String filtresADistanceTitre = "Filtrer les événements à distance";
  static const String voirLesResultats = "Voir les résultats";
  static const String effacer = "Effacer les filtres";

  // Filtres (mode démo)
  static const String distanceTitre = "Distance autour de la ville";
  static const String publicTitre = "Public";
  static const String objectifTitre = "Objectif";
  static const String secteurTitre = "Secteur d’activité";

  // Bloc « Événements » de Solutions (mode démo, maquettes Lumo du 11/12/2026) : les événements ont quitté la barre
  // du bas ; en attendant leur place dans Solutions, ce bloc ouvre les pages de l'ancien onglet.
  static const String blocSolutionsTitre = "Événements";
  static const String blocSolutionsTag = "WIP";
  static const String blocSolutionsTexte =
      "Les événements rejoignent Solutions. En attendant, retrouve-les ici, comme avant.";
  static const String blocSolutionsA11y = "Événements, en cours de construction, ouvrir";
}
