// Textes du POC « écrans de lancement, connexion et questionnaire » (maquette Figma POC-DSFR, page « POC questionnaire »,
// 02/12/2026). Vocabulaire de l'app : « suggestions d'actions », jamais « pistes ». « Mes pistes à explorer », titre de
// l'accueil, ne change pas.
abstract final class PocOnboardingTextes {
  // Écrans de présentation, après la photo d'accueil.
  static const marque = "1jeune1solution";
  static const passer = "Passer";
  static String pageA11y(int page, int total) => "Page $page sur $total";

  static const benefice1Debut = "Des suggestions\nd’actions\n";
  static const benefice1Surligne = "pour avancer.";
  static const benefice1Description = "Selon ta situation, on te propose des actions concrètes à faire à ton rythme.";
  static const benefice1Carte1 = "Je me renseigne sur les aides au permis";
  static const benefice1Carte2 = "Je découvre un métier qui me plaît";
  static const benefice1Carte3 = "Je prépare mon CV pour postuler";

  static const benefice2Debut = "Les aides\nauxquelles\n";
  static const benefice2Surligne = "tu as droit.";
  static const benefice2Description = "Logement, transport, santé : retrouve les aides et les dispositifs faits pour toi.";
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

  static const benefice4Debut = "Un conseiller\n";
  static const benefice4Surligne = "à tes côtés.";
  static const benefice4Description =
      "Si tu es accompagné par France Travail ou une Mission Locale, échange avec ton conseiller et avance avec lui.";
  static const benefice4Conseillere = "Samia, ta conseillère";
  static const benefice4MessageConseillere = "Salut Léa ! J’ai vu que l’alternance t’intéresse. On en parle jeudi ?";
  static const benefice4MessageJeune = "Oui, carrément ! 👍";
  static const benefice4RendezVous = "Jeudi · 14h";
  static const benefice4RendezVousAjoute = "Ajouté à ton agenda";

  // « Tu commences comment ? » (page de connexion).
  static const connexionDebut = "Dis-nous\noù tu en es.\nOn te trouve\n";
  static const connexionSurligne = "des suggestions.";
  static const connexionCarte1 = "Je me renseigne sur les aides au permis";
  static const connexionCarte2 = "Je consulte les offres d'emploi en alternance";
  static const connexionCarte3 = "J'échange avec des pros du métier qui m'intéresse";
  static const connexionChoixTitre = "Comment veux-tu continuer ?";
  static const connexionChoixDescription =
      "Dis-nous si un conseiller France Travail ou Mission Locale t’accompagne déjà. On adapte la suite pour toi.";
  static const connexionAvecConseiller = "J’ai un conseiller : me connecter";
  static const connexionSansConseiller = "Je n’ai pas de conseiller";

  // Fenêtre du bas « Choisis ton organisme ».
  static const organismeTitre = "Choisis ton organisme";
  static const organismeDescription = "Utilise le compte de ton accompagnement.";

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
  static const questionnaireIndispensable = "Indispensable pour tes suggestions";
  static String compteur(int nombre) =>
      nombre > 1 ? "$nombre suggestions trouvées pour toi" : "$nombre suggestion trouvée pour toi";

  // Chargement.
  static const chargementBadge = "⏳ Analyse en cours";
  static String chargementTitreDebut(int nombre) => nombre > 1 ? "suggestions d’actions\ntrouvées " : "suggestion d’action\ntrouvée ";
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

  // « C'est prêt ».
  static const pretBadge = "C’est prêt";
  static String pretTitreDebut(String? prenom) {
    final prenomNettoye = prenom?.trim() ?? '';
    return prenomNettoye.isEmpty ? "Voici tes\n" : "$prenomNettoye, voici tes\n";
  }

  static String pretTitreSurligne(int nombre) =>
      nombre > 1 ? "$nombre suggestions\nd’actions." : "$nombre suggestion\nd’action.";
  static String pretTheme(String libelle, int nombre) => "$libelle · $nombre";
  static const pretQuestion = "Par laquelle tu commences ?";
  static const pretNoteInvite = "Coche une suggestion quand tu l’as faite : tu vois où tu en es.";
  static const pretEncartTitre = "✅ Coche une suggestion quand tu l’as faite";
  static const pretEncartTitreA11y = "Coche une suggestion quand tu l’as faite";
  static const pretEncartTexte = "Elle s’ajoute à ton agenda et ton conseiller est prévenu.";
  static const pretCommencer = "Commencer par cette suggestion";
  static const pretGroupeA11y = "Par laquelle tu commences ?";
}
