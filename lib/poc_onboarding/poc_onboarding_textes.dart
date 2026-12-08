// Textes du POC « écrans de lancement, connexion et questionnaire » (maquette Figma POC-DSFR, page « POC questionnaire »,
// 02/12/2026). Vocabulaire de l'app : « suggestions d'actions », jamais « pistes ». « Mes pistes à explorer », titre de
// l'accueil, ne change pas.
abstract final class PocOnboardingTextes {
  // Écrans de présentation, après la photo d'accueil (plus de « Passer » depuis le 08/12/2026).
  static const marque = "1jeune1solution";
  static String pageA11y(int page, int total) => "Page $page sur $total";

  static const benefice1Debut = "Des suggestions\nd’actions\n";
  static const benefice1Surligne = "pour avancer.";
  static const benefice1Description = "Selon ta situation, on te propose des actions concrètes à faire à ton rythme.";
  static const benefice1Carte1 = "Je me renseigne sur les aides au permis";
  static const benefice1Carte2 = "Je découvre un métier qui me plaît";
  static const benefice1Carte3 = "Je prépare mon CV pour postuler";

  static const benefice2Debut = "Les aides\nauxquelles\n";
  static const benefice2Surligne = "tu as droit.";
  static const benefice2Description =
      "Logement, transport, santé : retrouve les aides et les dispositifs faits pour toi.";
  static const benefice2Logement = "Logement";
  static const benefice2Mobilite = "Mobilité";
  static const benefice2Sante = "Santé";
  static const benefice2Repas = "Repas";
  static const benefice2AidesDispo = "Aides dispo";

  static const benefice3Debut = "Des offres\nprès de\n";
  static const benefice3Surligne = "chez toi.";
  static const benefice3Description = "Emplois, alternances, stages, salons… choisis ce qui correspond à ton projet.";
  static const benefice3Cdi = "CDI · 3 km";
  static const benefice3Alternance = "Alternance · 5 km";
  static const benefice3Salon = "Salon · 2 km";
  static const benefice3Toi = "Toi";

  // Maquette « B4 - Bénéfice 4/4 » du 08/12/2026 (420:1918). La bulle garde « l’alternance t’intéresse » : jamais
  // « piste » dans le POC.
  static const benefice4Debut = "Déjà accompagné ?\n";
  static const benefice4Surligne = "Retrouve ton\nconseiller.";
  static const benefice4Description = "Avec France Travail ou une Mission Locale, échange avec lui dans l’app.";
  static const benefice4Conseillere = "Samia, ta conseillère";
  static const benefice4MessageConseillere = "Salut Léa ! J’ai vu que l’alternance t’intéresse. On en parle jeudi ?";
  static const benefice4MessageJeune = "Oui, carrément ! 👍";
  static const benefice4RendezVous = "Jeudi · 14h";
  static const benefice4RendezVousAjoute = "Ajouté à ton agenda";

  // Page de connexion classique (maquette « L - Login · Choisis un compte », 03/12/2026) : les autres textes sont ceux
  // de la page de connexion de l'app.
  static const connexionTitre = "Choisis ton compte.";

  // Écran d'avant le questionnaire.
  static String promesseDebut(String? prenom) {
    final prenomNettoye = prenom?.trim() ?? '';
    return prenomNettoye.isEmpty ? "On te prépare\n" : "$prenomNettoye, on te prépare\n";
  }

  static const promesseSurligne = "des suggestions\nd’actions.";
  static String promesseQuestions(int nombre) => "📝 $nombre questions";
  static const promesseDuree = "⏱ Environ 2 min";
  static const promesseEtape1Titre = "Tu nous dis où tu en es";
  static const promesseEtape1Texte = "Ta situation, ce que tu cherches, tes difficultés.";
  static const promesseEtape2Titre = "On te propose des suggestions d’actions";
  static const promesseEtape2Texte = "Adaptées à ta situation, près de chez toi.";
  static const promesseEtape3Titre = "Tu choisis celles que tu fais";
  static const promesseEtape3TexteInvite = "Coche-les quand c’est fait pour suivre tes progrès.";
  static const promesseEtape3TexteAccompagne =
      "Coche-les quand c’est fait : elles vont dans ton agenda et ton conseiller est prévenu.";
  static const promessePasser = "Tu peux passer une question si tu ne sais pas.";
  static const promesseCommencer = "Commencer le questionnaire";

  // Questionnaire.
  static const questionnairePlusTard = "Plus tard";
  static const questionnaireObligatoire = "Obligatoire pour tes suggestions";
  static String continuerAvecSuggestions(int nombre) =>
      nombre > 1 ? "Continuer · $nombre suggestions" : "Continuer · $nombre suggestion";
  static String compteur(int nombre) =>
      nombre > 1 ? "$nombre suggestions trouvées pour toi" : "$nombre suggestion trouvée pour toi";

  // Chargement.
  static const chargementBadge = "⏳ Analyse en cours";
  static String chargementTitreDebut(int nombre) =>
      nombre > 1 ? "suggestions d’actions\ntrouvées " : "suggestion d’action\ntrouvée ";
  static const chargementTitreSurligne = "pour toi.";
  static const chargementTexte = "Encore quelques secondes : on les trie pour que les plus utiles arrivent en premier.";
  static const chargementEtapeProfil = "On lit ton profil";
  static const chargementEtapeProximite = "On cherche près de chez toi";
  static const chargementEtapeTri = "On trie tes suggestions";
  static const chargementEtapeAccueil = "On prépare ton accueil";
  static String chargementA11y(int nombre) => "${compteur(nombre)}. Analyse en cours.";
  static String etapeTermineeA11y(String etape) => "$etape, terminé";
  static String etapeEnCoursA11y(String etape) => "$etape, en cours";
  static String etapeAVenirA11y(String etape) => "$etape, à venir";

  // « C'est prêt » : les objectifs et freins cochés (maquette « U7 », 08/12/2026, 420:2270).
  static const pretBadge = "C’est prêt";
  static String pretTitreDebut(String? prenom) {
    final prenomNettoye = prenom?.trim() ?? '';
    return prenomNettoye.isEmpty ? "Par quoi\n" : "$prenomNettoye, par quoi\n";
  }

  static const pretTitreSurligne = "tu commences ?";
  static String pretTexte({required bool avecObjectifs, required bool avecFreins}) => switch ((
    avecObjectifs,
    avecFreins,
  )) {
    (true, true) => "Tes suggestions sont prêtes pour chacun de tes objectifs et freins.",
    (false, true) => "Tes suggestions sont prêtes pour chacun de tes freins.",
    _ => "Tes suggestions sont prêtes pour chacun de tes objectifs.",
  };
  static String pretObjectif(int nombre) => "Objectif · ${_suggestions(nombre)}";
  static String pretFrein(int nombre) => "Frein · ${_suggestions(nombre)}";
  static const pretCommencer = "Commencer par cet objectif";
  static const pretGroupeA11y = "Par quoi tu commences ?";

  static String _suggestions(int nombre) => nombre > 1 ? "$nombre suggestions" : "$nombre suggestion";

  // Accueil : bloc « Comment ça marche ? » (maquettes 420:2336 et 420:2515), jusqu'à la 1re coche d'une tâche.
  static const commentCaMarcheTitre = "Comment ça marche ?";
  static const commentCaMarcheFermerA11y = "Fermer « Comment ça marche ? »";
  static const commentCaMarcheAvecConseiller = [
    ('✅', "Coche une action quand tu l’as faite."),
    ('📅', "Elle s’ajoute à ton agenda."),
    ('👩🏽‍💼', "Ton conseiller en est informé."),
    ('🗑️', "Tu peux supprimer celles qui ne t’intéressent pas."),
  ];
  static const commentCaMarcheSansConseiller = [
    ('✅', "Coche une action quand tu l’as faite."),
    ('📈', "Tu vois tes progrès sur chaque objectif."),
    ('🗑️', "Tu peux supprimer celles qui ne t’intéressent pas."),
  ];
}
