import 'package:pass_emploi_app/poc_orientation/riasec.dart';

// Textes du parcours « Trouve des métiers faits pour toi » (maquettes validées le 03/12/2026). Le jeune est tutoyé ;
// le message qu'il partage à son conseiller vouvoie le conseiller.
abstract final class ParcoursMetiersTextes {
  // Portes d'entrée : la tuile du plan d'action, l'assistant, les offres, la fin du questionnaire.
  static const tuileNouveau = "Nouveau";
  static const tuileDuree = "3 minutes";
  static const tuileTitre = "Trouve des métiers faits pour toi";
  static const tuileTexte = "24 choix rapides, et tu repars avec ta liste de métiers.";
  static const tuileCommencer = "C’est parti";
  static const tuileEnCours = "En cours";
  static String tuileEncore(int minutes) => minutes <= 1 ? "Encore 1 minute" : "Encore $minutes minutes";
  static String tuileOuTuEnEs(int choix) => "Tu en es au ${choix == 1 ? "1er" : "${choix}e"} choix sur 24.";
  static const tuileReprendre = "Reprendre";
  static const tuileDansLApplication = "Dans l’application";
  static const mesMetiers = "Mes métiers";
  static String mesMetiersResume(int tentent, int aDecouvrir) =>
      "${tentent > 1 ? "$tentent qui me tentent" : "$tentent qui me tente"} · $aDecouvrir à découvrir";
  static const offresTitre = "Tu ne sais pas quoi chercher ?";
  static const offresTexte = "Trouve des métiers faits pour toi, en 3 minutes.";
  static const questionnaireProposition = "Je trouve des métiers faits pour moi";
  static const questionnairePropositionDetail = "3 minutes, dans l’application";
  static const assistantReponse =
      "C’est normal de ne pas savoir. En 3 minutes, je peux te proposer des métiers qui te ressemblent.";

  // Avant de commencer
  static const retour = "Retour";
  static const introDebut = "Trouve des métiers\n";
  static const introSurligne = "faits pour toi.";
  static const introChoix = "24 choix";
  static const introDuree = "Environ 3 min";
  static const introEtapes = [
    ("Tu choisis ce que tu préfères", "Entre deux activités, à chaque fois."),
    ("On te propose des métiers", "Ceux qui vont avec ce que tu aimes."),
    ("Tu gardes ceux qui te tentent", "Et tu vois par où commencer."),
  ];
  static const introNote =
      "Pas de bonne ni de mauvaise réponse. Ton conseiller voit tes choix seulement si tu les partages.";
  static const introNoteSansConseiller = "Pas de bonne ni de mauvaise réponse. Tes choix restent sur ton téléphone.";
  static const introCommencer = "C’est parti";
  static const introMetierEnTete = "J’ai déjà un métier en tête";
  static const demoResultatDePaul = "Démo : voir le résultat de Paul";

  // Les 24 choix
  static const choixPrecedent = "Choix précédent";
  static const quitter = "Quitter";
  static const tuPreferes = "Tu préfères…";
  static const ou = "ou";
  static const aucunDesDeux = "Aucun des deux";
  static const dejaLaMoitie = "Déjà la moitié";
  static const onAffine = "On affine : entre ce que tu préfères";

  // La recherche
  static const rechercheBadge = "On cherche pour toi";
  static const rechercheTitreDebut = "métiers passés en revue ";
  static const rechercheTitreSurligne = "pour toi.";
  static const rechercheTexte = "Encore quelques secondes : on garde ceux qui te ressemblent.";
  static const rechercheEnCours = "Recherche en cours";
  static List<String> rechercheEtapes(String? ville) => [
    "On lit tes 24 choix",
    "On cherche les métiers qui vont avec",
    ville == null ? "On regarde s’ils recrutent près de chez toi" : "On regarde s’ils recrutent à $ville",
    "On prépare ta liste",
  ];

  // Ses métiers
  static const fermer = "Fermer";
  static const pret = "C’est prêt";
  static const tuAimes = "Tu aimes ";
  static String cequilAime(List<Riasec> familles) => "${listeNaturelle([for (final f in familles) f.aimer])}.";
  static const unPeuDeTout = "un peu de tout.";
  static const themesTitreDebut = "Des métiers ";
  static const themesTitreSurligne = "à ton goût.";
  static String introTestGras(int nombre) =>
      nombre > 1 ? "$nombre métiers qui te ressemblent" : "$nombre métier qui te ressemble";
  static String introThemesGras(int nombre) => nombre > 1 ? "$nombre métiers" : "$nombre métier";
  static const introThemesSuite = " qui vont avec ce que tu aimes";
  static const introVoici = "Voici ";
  static const introCoeur = ". Touche le cœur de ceux qui te tentent.";
  static const introVarie = "Voici des métiers très différents, pour te donner des idées. Touche le cœur de ceux qui te tentent.";
  static const aucunMetierTrouve = "On n’a pas trouvé de nouveau métier à te proposer.";
  static const pourquoiCesMetiers = "Pourquoi ces métiers ?";
  static const pourquoiIntro = "Dans tes 24 choix, voici ce que tu as choisi le plus souvent :";
  static String fois(int nombre) => "$nombre fois";
  static String pourquoiConclusion(List<Riasec> dominants) =>
      "On te propose donc des métiers ${listeNaturelle([for (final f in dominants) f.ouLon])}.";
  static const pourquoiPlat =
      "Tes choix vont dans tous les sens : on te propose des métiers très différents, pour te donner des idées.";
  static const pourquoiMethode = "Méthode utilisée par les conseillers d’orientation.";
  static const refaireMesChoix = "Refaire mes choix";
  static String parceQueTuAimes(Riasec famille) => "Parce que tu aimes ${famille.aimer}";
  static const aucunNeMeTente = "Aucun ne me tente";
  static const choisisAuMoinsUn = "Choisis au moins un métier";
  static String continuerAvec(int nombre) => nombre > 1 ? "Continuer avec $nombre métiers" : "Continuer avec 1 métier";
  static const envieDePreciser = "Envie de préciser ?";
  static const envieDePreciserTexte = "Choisis ce que tu aimes parmi 30 thèmes.";
  static const aucunTitre = "Aucun ne te tente ?";
  static const aucunTexte = "Pas de souci, on cherche autrement.";
  static const voirAutres = "Voir 6 autres métiers";
  static const voirAutresTest = "Toujours d’après tes choix.";
  static const voirAutresThemes = "Toujours d’après ce que tu aimes.";
  static const choisirCeQueJaime = "Choisir ce que j’aime";
  static const choisirCeQueJaimeTexte = "La nature, les animaux, la cuisine… 30 thèmes.";
  static const enParler = "En parler à mon conseiller";
  static const enParlerTexte = "Il peut t’aider à trouver des idées.";
  static const plusTard = "Plus tard";

  // La carte d'un métier
  static String salaire(String min, String max) => "$min € à $max € brut par mois";
  static const caRecrute = "Ça recrute près de chez toi";
  static String coeur(String metier) => "Ça me tente : $metier";
  static const commenceParLaVideo = "Commence par la vidéo du métier";
  static const ensuitePro = "Ensuite : parle à quelqu’un qui fait ce métier";
  static const ensuiteImmersion = "Ensuite : essaie le métier quelques jours";
  static const ensuiteFormation = "Ensuite : regarde comment te former";
  static const ensuiteOffres = "Ensuite : regarde les offres près de chez toi";
  static const dApresTesChoix = "D’après tes choix";
  static const dApresCeQueTuAimes = "D’après ce que tu aimes";

  // La fiche
  static const pourquoiCeMetier = "Pourquoi ce métier pour toi ?";
  static const dansCeMetier = "Dans ce métier, ";
  static String tonPrefere(Riasec famille) => " ${famille.nomJeune}, c’est ce que tu as préféré dans tes choix.";
  static String aussiChoisi(Riasec famille) => " ${famille.nomJeune}, tu l’as aussi beaucoup choisi.";
  static const prochaineEtape = "Ta prochaine étape";
  static const etapeProBouton = "Trouver un pro";
  static const etapeImmersionBouton = "Chercher une immersion";
  static const etapeFormationBouton = "Voir les formations";
  static const etapeOffresBouton = "Voir les offres";
  static String etapeNumero(int numero, String titre, String detail) => "Étape $numero : $titre. $detail";
  static String autourDe(String ville) => "Autour de $ville";
  static String offresEnUnAn(String nombre) => "$nombre offres d’emploi en un an";
  static String salairePropose(String min, String max) =>
      "Salaire proposé : souvent entre $min € et $max € brut par mois";
  static String partCdi(int part) => "$part % des embauches se font en CDI";
  static String source(String territoire) => "Source : France Travail, Data Emploi, $territoire.";
  static const auQuotidien = "Ce qu’on fait au quotidien";
  static const commentYArriver = "Comment y arriver";
  static String tousLesChiffres(String ville) => "Tous les chiffres autour de $ville";
  static String offresEtSalaires(String ville) => "Autour de $ville : offres et salaires";
  static const presDeChezToi = "Près de chez toi";
  static const pasPourMoi = "Pas pour moi";
  static const caMeTente = "Ça me tente";
  static const retirerDeMesMetiers = "Retirer de mes métiers";
  static const parOuCommencer = "Par où commencer ?";
  static const videoTitre = "Regarde le métier en vidéo";
  static const videoDetail = "Parcoursmétiers.tv · quelques minutes";
  static const videoBouton = "Regarder la vidéo";
  static const ajouterAuPlan = "Ajouter à mon plan";
  static const dansTonPlan = "Dans ton plan";
  static const ajouteTitre = "Ajouté à ton plan d’action";
  static const ajouteTexte = "Tu retrouves cette suggestion sur l’accueil, dans « Découvrir des métiers ».";
  static const voirMonPlan = "Voir mon plan";
  static const ensuite = "Ensuite";
  static const etapeProTitre = "Parle à quelqu’un qui fait ce métier";
  static const etapeProDetail = "My Job Glasses";
  static const etapeImmersionTitre = "Essaie le métier quelques jours";
  static const etapeImmersionDetail = "Une immersion en entreprise, dans l’application";
  static const etapeFormationTitre = "Regarde comment te former";
  static const etapeFormationDetail = "Les diplômes et les formations près de chez toi";
  static const etapeOffresTitre = "Regarde les offres près de chez toi";
  static String etapeOffresDetail(String? nombre, String? ville) => nombre != null && ville != null
      ? "$nombre offres en un an autour de $ville"
      : "Les offres d’emploi, dans l’application";
  static const leMetier = "Le métier";
  static String tacheVideo(String metier) => "Je regarde une vidéo sur le métier $metier";
  static const tacheVideoService = "Parcoursmétiers.tv";

  // Mes métiers
  static String ongletTentent(int nombre) => "Ça me tente · $nombre";
  static String ongletADecouvrir(int nombre) => "À découvrir · $nombre";
  static const ongletADecouvrirSansNombre = "À découvrir";
  static const partager = "Partager à mon conseiller";
  static const autresIdees = "Trouver d’autres idées";
  static const envieDEnParler = "Envie d’en parler à quelqu’un ?";
  static const envieDEnParlerTexte = "Un conseiller peut t’aider à choisir.";
  static String retire(String metier) => "« $metier » est retiré de ta liste.";
  static const annuler = "Annuler";
  static const videTentent = "Touche le cœur d’un métier pour le retrouver ici.";
  static const videADecouvrir = "Pas encore de métier à découvrir. Trouve des idées en quelques minutes.";

  // Trouver d'autres idées
  static const refaireTexte = "3 minutes. Les métiers que tu as gardés restent.";
  static const faireLeTestTexte = "24 choix rapides, environ 3 minutes.";
  static const chercherUnMetier = "Chercher un métier";
  static const chercherUnMetierTexte = "Tu as déjà un métier en tête ? Cherche-le par son nom.";

  // Partager à mon conseiller
  static const partageIntro =
      "Ton conseiller reçoit ce message dans ta messagerie. Tu peux le modifier avant de l’envoyer.";
  static const partageLabel = "Ton message";
  static const partageEnvoyer = "Envoyer";
  static const partageDemo = "Démo : le message s’ajoute à la messagerie de la démo, rien n’est envoyé.";
  static const partageSucces = "Message envoyé à ton conseiller";

  // Écrit au nom du jeune et lu par le conseiller : on vouvoie le conseiller.
  static const messageBonjour = "Bonjour,";
  static const messageQuiMeTentent = "Voici les métiers qui me tentent :";
  static String messageProfil(List<String> familles) =>
      "D’après mes réponses à un test, mon profil RIASEC est ${listeNaturelle(familles)}.";
  static String messageThemes(List<String> themes) => "J’aime : ${themes.map(_minuscule).join(", ")}.";
  static const messageConclusion = "Pourrons-nous en parler ensemble ?";
  static const messageAucun =
      "J’ai fait le test pour trouver des métiers qui me ressemblent, mais aucun ne me tente pour l’instant.";
  static const messageAide = "Pourriez-vous m’aider à trouver des idées ?";

  // Ce que j'aime
  static const themesTitre = "Qu’est-ce que tu aimes ?";
  static const themesIntro = "Choisis jusqu’à 3 thèmes. On te propose les métiers qui vont avec.";
  static const themesGroupe = "Thèmes";
  static String themesChoisis(int nombre) =>
      nombre > 1 ? "$nombre thèmes choisis sur 3" : "$nombre thème choisi sur 3";
  static const themesMaximum = "Tu as déjà choisi 3 thèmes. Retire-en un pour en choisir un autre.";
  static const voirLesMetiers = "Voir les métiers";

  // Les 30 centres d'intérêt de ROME, en mots courts, dans l'ordre alphabétique des maquettes (code ROME, nom court).
  static const themes = <(String, String)>[
    ('17', 'Les animaux'),
    ('30', 'L’art, créer'),
    ('28', 'Les autres cultures'),
    ('15', 'Les chiffres'),
    ('8', 'Communiquer, convaincre'),
    ('19', 'Conduire, piloter'),
    ('4', 'Le contact avec les gens'),
    ('26', 'Les coulisses du spectacle'),
    ('1', 'Créer, construire, rénover'),
    ('27', 'La cuisine'),
    ('7', 'Dessiner'),
    ('2', 'Diriger une équipe'),
    ('10', 'Faire des découvertes'),
    ('3', 'Faire du commerce'),
    ('11', 'Faire respecter la loi'),
    ('12', 'Jouer avec les mots'),
    ('21', 'M’occuper d’enfants'),
    ('9', 'La nature'),
    ('29', 'Les nouvelles technologies'),
    ('18', 'Organiser, planifier'),
    ('22', 'Prendre soin des autres'),
    ('23', 'Protéger et secourir'),
    ('20', 'Protéger l’environnement'),
    ('25', 'Les sensations fortes'),
    ('5', 'Le service public'),
    ('13', 'Le sport, bouger'),
    ('24', 'Transmettre, enseigner'),
    ('14', 'Le travail manuel'),
    ('6', 'Le travail précis'),
    ('16', 'Voyager, me déplacer'),
  ];

  // Chercher un métier
  static const chercherChamp = "Nom du métier";
  static String chercherNombre(int nombre) => switch (nombre) {
    0 => "Aucun métier",
    1 => "1 métier",
    _ => "$nombre métiers",
  };
  static const chercherAide = "Tu ne trouves pas ? Essaie un autre mot, ou pars de ce que tu aimes.";
  static const chercherDemo = "Démo : seuls les métiers de la démo s’affichent.";

  // « Social et Entreprenant », ou « Social, Entreprenant et Conventionnel » quand trois familles sont à égalité.
  static String listeNaturelle(List<String> mots) {
    if (mots.length < 2) return mots.join();
    return "${mots.take(mots.length - 1).join(", ")} et ${mots.last}";
  }

  static String _minuscule(String texte) => texte.isEmpty ? texte : texte[0].toLowerCase() + texte.substring(1);
}
