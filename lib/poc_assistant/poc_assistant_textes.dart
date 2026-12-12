// Textes du POC « assistant IA » (maquettes du 03/12/2026). Mode démo seulement : les réponses sont écrites à
// l'avance, aucun service d'IA n'est appelé et rien ne part sur le réseau. Seule exception, l'essai « Albert » du
// 07/12/2026, dans une version compilée exprès (voir poc_assistant_albert.dart). Vocabulaire de l'app : « suggestions
// d'actions », jamais « pistes ». « Mes pistes à explorer », titre de l'accueil, ne change pas.
abstract final class PocAssistantTextes {
  static const badgeIa = "IA";

  // Accueil : ce que dit un rappel de Lumo, et le rappel de rendez-vous.
  static String ligneReprise(String nomCourt) => "On reprend $nomCourt\u{00A0}?";
  static String ligneFil(String nomCourt) => "Une idée pour $nomCourt";
  static String ligneEvenement(String nomCourt) => "Un événement pour $nomCourt";

  static const rdvSurtitre = "Ton prochain rendez-vous";
  static const rdvTitre = "Point mensuel avec ton conseiller";
  static const rdvFranceTravail = "France Travail Lille";
  static const rdvMissionLocale = "Mission Locale de Lille";
  static String rdvLieu(String lieu) => "14h · $lieu";
  static String rdvA11y(String jour, String lieu) => "$rdvSurtitre\u{00A0}: $jour à 14 heures. $rdvTitre, $lieu";

  // Présentation, à la première ouverture.
  static const introConseiller =
      "Ton conseiller ne lit pas nos échanges. Il voit seulement les actions que tu déclares.";
  static const introPrudence = "N’écris pas de mot de passe, de numéro de sécurité sociale ni de détails médicaux.";
  static const introCestParti = "C’est parti";
  static const donneesTitre = "Comment mes données sont utilisées";
  static const donneesMessages =
      "Tes messages servent seulement à chercher des aides, des services et des offres pour toi.";
  static const donneesEffacer = "Tu peux effacer ta conversation quand tu veux, depuis les réglages de Lumo.";
  static const donneesProvisoire = "Cette page sera complétée avant la mise en service de l’assistant.";

  // Lumo (maquettes du 11/12/2026) : la barre du bas du mode démo. L'assistant a son onglet, « Lumo », et « Offres »
  // s'y appelle « Solutions ».
  static const lumo = "Lumo";
  static const lumoOngletRappelA11y = "Lumo, un rappel t’attend";
  static const ongletSolutions = "Solutions";

  // Lumo, démarrage (maquette O1) : la présentation, dans une fenêtre du bas, à la première ouverture.
  static const lumoSalut = "Salut\u{00A0}! Moi, c’est Lumo 👋";
  static const lumoRole = "Je t’aide à trouver des réponses et à avancer dans tes démarches.";
  static const lumoIaTitre = "Je suis une intelligence artificielle";
  static const lumoIaTexte = "Je peux me tromper. Pour une info importante, vérifie avec ton conseiller.";
  static const lumoGardeTitre = "Rien n’est gardé";
  static const lumoGardeTexte =
      "La conversation s’efface chaque jour. Ne donne pas d’infos sensibles\u{00A0}: santé, numéro de sécurité "
      "sociale…";
  static const lumoInfos = "Comment tes infos sont utilisées";
  static const lumoAlbert = "Basé sur Albert, l’IA de l’État. Il cherche seulement dans l’app.";

  // Lumo, le fil (maquettes O2, A2, A3).
  static const noteIa = "Les réponses sont écrites par une IA. Elles peuvent contenir des erreurs.";
  static const noteIaLien = "En savoir plus";
  static String salutTitre(String prenom) => prenom.isEmpty ? "Salut 👋" : "Salut $prenom 👋";
  static const salutTexte =
      "Je cherche pour toi dans l’app\u{00A0}: les offres, les événements, les métiers et les services.";
  static const parQuoiCommencer = "Par quoi tu veux commencer\u{00A0}?";
  static const indiceEcrire = "Tu peux aussi écrire ou dicter ta question en bas.";
  static const saisieMention = "Lumo est une IA\u{00A0}: il peut se tromper. Rien n’est gardé.";
  static const avisQuestion = "Cette réponse t’aide\u{00A0}?";
  static const pointsClesA11y = "Points clés";
  static const sources = "Sources";
  // Ce que Lumo a regardé pour répondre, quand ce n'est pas une ligne du référentiel.
  static const sourceRecherche = "Recherche de l’app";
  static const sourcePlan = "Ton plan d’action";
  static const sourceEvenements = "Événements de l’app";
  static const pourAllerPlusLoin = "Pour aller plus loin";
  static const besoinDUnePersonne = "Besoin d’une personne\u{00A0}?";
  static const nouvelleConversation = "Nouvelle conversation";
  static const nouvelleConversationTitre = "Commencer une nouvelle conversation\u{00A0}?";
  static const nouvelleConversationTexte =
      "Tes messages avec Lumo seront effacés. Tes rappels, ton plan d’action et ton agenda ne changent pas.";
  static const nouvelleConversationConfirmer = "Nouvelle conversation";
  static const rappelSignature = "Rappel";

  // Lumo, la carte d'une recherche préparée (maquettes A3, B1).
  static const voirLesOffres = "Voir les offres";
  static const creerUneAlerte = "Créer une alerte";
  static String autourDe(String commune, [int? rayonKm]) =>
      rayonKm == null ? "Autour de $commune" : "Autour de $commune · $rayonKm\u{00A0}km";
  static const rechercheDescription = "J’ouvre la page de recherche de l’app.";
  static const rechercheDescriptionPrete = "J’ouvre les offres avec ta recherche prête.";

  // Lumo, démo sans Albert : la réponse à une demande d'alternance (maquette A3).
  static String alternanceReponse({required bool logistique, required bool presDeChezToi}) =>
      "J’ai préparé ta recherche d’${logistique ? 'alternances en logistique' : 'offres en alternance'}"
      "${presDeChezToi ? ', près de chez toi' : ''}. Les offres sont dans l’onglet Solutions.";
  static const alternanceLogistiqueTitre = "Alternances en logistique";
  static const alternanceLogistiqueMots = "logistique";
  static const pointAlternance = "L’alternance mêle cours et travail en entreprise, avec un salaire.";
  static const pointAlerte = "Crée une alerte pour recevoir les nouvelles offres.";
  static const tagEmploi = "Emploi";
  static const tagAlternance = "Alternance";
  static const tagServiceCivique = "Service civique";
  static const tagImmersion = "Immersion";
  static const tagEvenements = "Événements";

  // Lumo, les rappels (maquettes O3, O4).
  static const rappelsProposition = "Je peux aussi te faire des rappels, pour ne rien laisser passer.";
  static const rappelsQuand = "Je t’écris ici quand\u{00A0}:";
  static const rappelsCandidature = "une candidature reste sans réponse";
  static const rappelsAction = "une action de ton plan est à faire";
  static const rappelsRdv = "un rendez-vous ou un événement approche";
  static const rappelsCeQueJeRegarde =
      "Pour ça, je regarde ton plan d’action, tes candidatures et ton agenda. Pas tes messages avec ton conseiller.";
  static const rappelsOui = "Oui, active les rappels";
  static const rappelsNoteTitre = "C’est noté ✅";
  static const rappelsNoteTexte =
      "Quand j’ai un rappel, je te l’écris ici. Tu verras une pastille sur l’onglet Lumo et un message sur ton "
      "accueil.";
  static String rappelsFrequenceTexte(int parSemaine) => "Je t’écris au maximum $parSemaine fois par semaine.";
  static const rappelsAussiNotification = "Me prévenir aussi par notification";
  static const rappelsChangerFrequence = "Changer la fréquence";
  static const rappelsArreter = "Tu peux tout arrêter dans les paramètres.";
  static const rappelsNotificationActivee = "C’est fait\u{00A0}: je te préviens aussi par notification.";
  static const rappelsRefuses = "D’accord. Tu pourras les activer quand tu veux, dans les paramètres.";
  static const rappelsActives = "Rappels activés";

  // Lumo, un rappel dans le fil et sur l'accueil (maquettes R1, R2, B1). Scénario de la démo : une candidature que
  // le jeune a déclarée dans l'application, et de nouvelles offres. Lumo ne dit jamais plus que ce que le jeune a noté.
  static const tuileRappel = "Un rappel de Lumo";
  static String tuileRappelA11y(String mot) => "Un rappel de Lumo\u{00A0}: $mot. Ouvrir Lumo";
  static String tuileCandidature(String entreprise, int jours) =>
      "Relance $entreprise\u{00A0}: sans réponse depuis $jours jours";
  static const tuileOffres = "De nouvelles alternances de cariste près de chez toi";
  static String rappelCandidature(String prenom, String entreprise, int jours) =>
      "Salut${prenom.isEmpty ? '' : ' $prenom'}\u{00A0}! Tu as postulé chez $entreprise il y a $jours jours, sans "
      "réponse. On regarde ça ensemble\u{00A0}?";
  static String notificationCandidatureTitre(String entreprise) => "Relancer $entreprise\u{00A0}?";
  static String notificationCandidatureCorps(int jours) =>
      "Tu as postulé il y a $jours jours, sans réponse. Lumo peut préparer un message.";
  static const notificationOffresTitre = "De nouvelles offres pour toi";
  static const notificationOffresCorps = "Des alternances de cariste sont parues près de chez toi.";
  static const relanceOui = "Oui, prépare un message";
  static const pourquoiRappel = "Pourquoi ce rappel\u{00A0}?";
  // L'app sait que le jeune a dit avoir postulé ; elle ne sait pas si l'employeur a répondu.
  static String reponsePourquoiRappel(String entreprise, int jours) =>
      "Tu as noté dans l’app avoir postulé chez $entreprise il y a $jours jours. Je ne sais pas si on t’a répondu\u{00A0}: "
      "c’est pour ça que je te pose la question. Tu peux arrêter mes rappels dans les paramètres.";
  static const relancePreparation = "Je prépare ton message.";
  static const relanceIntro =
      "Voici un message que tu peux envoyer. Relis-le, puis mets ton prénom et ton nom à la fin.";
  static const relanceTitre = "Message de relance";
  static const relanceCopier = "Copier le message";
  static const relanceCopie = "Message copié";
  static const relanceConseil = "Envoie-le par e-mail, en réponse à ta candidature.";
  static const relanceSignature = "[Ton prénom et ton nom]";
  static String relanceMessage(String poste, String entreprise, int jours) =>
      "Bonjour,\n\nJe reviens vers vous concernant ma candidature pour le poste ${_de(poste)} chez $entreprise, envoyée "
      "il y a $jours jours. Ce poste m’intéresse toujours et je reste disponible pour un échange. Pourriez-vous "
      "m’indiquer où en est le recrutement\u{00A0}?\n\nCordialement,\n$relanceSignature";
  static const relancePlusTardReponse = "Ça marche, je t’en reparle dans quelques jours.";
  static const rappelOffres =
      "De nouvelles alternances de cariste sont parues près de chez toi. Elles correspondent à ta piste logistique.";
  static const rappelOffresTitre = "Cariste en alternance";
  static const rappelOffresMots = "cariste";
  static const rappelOffresDescription = "Les offres parues cette semaine, filtres déjà mis.";
  static const rappelOffresRayonKm = 30;
  static const rappelOffresPublieesDepuisJours = 7;
  static const offresPasInteresse = "Ça ne m’intéresse pas";
  static const reponseOffresPasInteresse = "D’accord, je ne te propose plus ces offres.";
  static const rappelAutreQuestion =
      "Tu peux aussi me poser une question sur une offre, un événement, un métier ou un service de l’app.";
  static const indiceAutreQuestion = "Tu peux aussi me poser une autre question en bas de l’écran.";
  static const questionPermis = "Le permis me bloque, je fais comment\u{00A0}?";
  static const questionJobDating = "Un job dating, ça se passe comment\u{00A0}?";

  // Lumo, « Pour toi » (maquette A1) : quand le jeune revient dans l'onglet, fil vide.
  static const pourToi = "Pour toi";
  static String pourToiNombre(int nombre) => nombre == 1 ? "1 suggestion" : "$nombre suggestions";
  static const pourToiDApres = "D’après ton plan d’action et tes candidatures.";
  static const pourquoiSuggestion = "Pourquoi cette suggestion\u{00A0}?";
  static const poseTaQuestion = "Pose ta question";
  static const poseTaQuestionAide = "Je cherche dans les offres, les événements, les métiers et les services de l’app.";
  static const pourToiOffresSurtitre = "Offres pour toi";
  static const pourToiOffresTitre = "Nouvelles alternances de cariste";
  static String pourToiOffresTexte(String commune) =>
      "Elles correspondent à ta piste logistique${commune.isEmpty ? '' : ', autour de $commune'}. Je t’emmène sur "
      "les offres, filtres déjà mis.";
  static String pourToiOffresPourquoi(String commune) =>
      "Parce que tu as regardé des offres de logistique en alternance${commune.isEmpty ? '' : ', autour de $commune'}.";
  static const pourToiRelanceSurtitre = "Relance";
  static String pourToiRelanceTitre(String entreprise) => "Relancer $entreprise";
  static String pourToiRelanceTexte(String poste, int jours) =>
      "Tu as postulé il y a $jours jours au poste ${_de(poste)}, sans réponse. Une relance montre ta motivation.";
  static const pourToiRelanceAction = "Écrire la relance";
  static String pourToiRelancePourquoi(String entreprise, int jours) =>
      "Parce que tu as noté dans l’app avoir postulé chez $entreprise il y a $jours jours. Je ne sais pas si on t’a "
      "répondu.";
  static const pourToiEvenementSurtitre = "Événement";
  static String pourToiEvenementTexte(String creneau, {required bool aDistance, String? organisateur}) => [
    "$creneau.",
    if (aDistance) "À suivre depuis chez toi.",
    if (organisateur != null && organisateur.isNotEmpty) "Organisé par $organisateur.",
  ].join(" ");
  static String pourToiEvenementPourquoi(String nomCourtPour) =>
      "Parce que cet événement peut t’aider pour $nomCourtPour, un objectif de ton plan d’action.";
  static const questionAlternance = "Je cherche une alternance en logistique";
  static const questionCariste = "Ça fait quoi, un cariste\u{00A0}?";

  // Onglet Lumo : réglages, zone de saisie.
  static const reglagesA11y = "Réglages de Lumo";
  static const saisieLabel = "Ta question";
  static const saisieEcoute = "Je t’écoute…";
  static const saisiePlaceholder = "Écris ou dicte ta question";
  static const dicter = "Dicter ma question";
  static const arreterDictee = "Arrêter la dictée";
  static const dicteeIndisponible = "La dictée n’est pas disponible sur cet appareil.";
  static const envoyer = "Envoyer";

  // Fil de la conversation.
  static const aujourdhui = "Aujourd’hui";
  static const hier = "Hier";
  static const signature = "Lumo";
  static const messageDeMoi = "Mon message";
  static const messageDeLAssistant = "Message de Lumo";
  static const pouceOui = "Cette réponse m’aide";
  static const pouceNon = "Cette réponse ne m’aide pas";
  static const merciAvis = "Merci pour ton retour";
  static const recherche = "Je cherche dans les services de l’app.";
  static const nonEnvoye = "Non envoyé";

  static const demandePermis = "Comment financer mon permis\u{00A0}?";
  static const demandeMetier = "Je ne sais pas quel métier choisir";
  static const demandeBenevolat = "Trouver une mission de bénévolat";
  static const demandeFinDeMois = "J’ai du mal à finir le mois";
  static const demandeSante = "Prendre soin de ma santé";
  static const demandeBilan = "Où j’en suis dans mon plan\u{00A0}?";

  static String actionsDuPlan(int nombre) =>
      nombre == 1 ? "Voici une action de ton plan\u{00A0}:" : "Voici $nombre actions de ton plan\u{00A0}:";
  static String actionsAAjouter(int nombre) => nombre == 1
      ? "Voici une action que tu peux ajouter à ton plan\u{00A0}:"
      : "Voici $nombre actions que tu peux ajouter à ton plan\u{00A0}:";
  static const introPermis = "Il existe des aides pour ça.";
  static const introBenevolat = "Bonne idée, ça compte dans un parcours.";
  static const introFinDeMois = "Tu n’es pas seul dans ce cas, et il existe des aides.";
  static const introSante = "Ta santé compte aussi.";
  static const introFormation = "Avec l’alternance, tu te formes tout en travaillant.";
  static const toutEstFait = "Tu as déjà fait toutes les actions de ton plan sur ce sujet. Bravo\u{00A0}!";

  static String bilan(int faites, int total) => faites == 0
      ? "Tu n’as pas encore déclaré d’action faite. Voici où tu en es\u{00A0}:"
      : faites == 1
      ? "Tu as fait 1 action sur $total. Voici où tu en es\u{00A0}:"
      : "Tu as fait $faites actions sur $total. Voici où tu en es\u{00A0}:";
  static const bilanSansPlan = "Ton plan d’action est vide pour l’instant. Tu peux le compléter depuis l’accueil.";
  static const queFaireEnsuite = "Que faire ensuite\u{00A0}?";
  static const laSuiteGenerique = "Voici une action pour continuer\u{00A0}:";

  // « Tu as pu le faire ? », au retour d'un lien.
  static const faitTitre = "Tu as pu le faire\u{00A0}?";
  static const faitExplication = "Si c’est fait, je l’enregistre dans ton agenda et ton conseiller en est informé.";
  static const faitOui = "Oui, c’est fait";
  static const faitPasEncore = "Pas encore";
  static const faitPasPourMoi = "Ce n’est pas pour moi";
  static const retourConversation = "Retour à la conversation";

  static const actionEnregistree = "Action enregistrée dans ton agenda";
  static const actionRetiree = "Action retirée de ton plan";
  static const actionRemise = "Action remise dans ton plan";
  static const actionAjoutee = "Action ajoutée à ton plan";
  static const objectifAjoute = "Objectif ajouté à ton plan";
  static const annuler = "Annuler";

  static String bravoSuite(String prenom, String nomCourt, String suite) =>
      "Bravo $prenom\u{00A0}! Une action de faite pour $nomCourt. La suite\u{00A0}: $suite.";
  static String bravoSuiteGenerique(String prenom, String nomCourt) =>
      "Bravo $prenom\u{00A0}! Une action de faite pour $nomCourt. Voici la suite\u{00A0}:";
  static String bravoObjectifTermine(String prenom, String objectif) =>
      "Bravo $prenom\u{00A0}! Tu as fait toutes les actions de «\u{00A0}$objectif\u{00A0}». 🎉";
  static String bravoSimple(String prenom) => "Bravo $prenom\u{00A0}! C’est enregistré.";
  static const plusTard = "Plus tard";
  static const autreChose = "Autre chose";
  // La conversation s'efface chaque jour : la suite se retrouve dans le plan, pas « ici ».
  static const reponsePlusTard = "Ça marche. Tu retrouveras la suite dans ton plan d’action, sur l’accueil.";
  static const reponseAutreChose = "Dis-moi avec tes mots ce que tu cherches.";

  static const reponsePasEncore = "Pas de souci, tu y reviendras quand tu peux. Je te le rappelle demain\u{00A0}?";
  static const rappelDemain = "Oui, demain";
  static const rappelWeekEnd = "Ce week-end";
  static const rappelNon = "Non merci";
  static const reponseRappelDemain = "C’est noté\u{00A0}: je te le rappelle demain.";
  static const reponseRappelWeekEnd = "C’est noté\u{00A0}: je te le rappelle ce week-end.";
  static const reponseRappelNon = "D’accord. Tu retrouveras cette action dans ton plan quand tu veux.";
  // Un rappel demandé s'écrit toujours dans Lumo. Sans les rappels activés, rien ne le signale sur l'accueil.
  static const rappelsCoupes =
      " Tu le verras en ouvrant Lumo. Pour être prévenu dès l’accueil, active mes rappels dans les paramètres.";

  static const reponsePasPourMoi =
      "D’accord, je l’ai retirée de ton plan. Tu me dis pourquoi\u{00A0}? Ça m’aide à mieux te proposer.";
  static const raisonDejaFait = "Je l’ai déjà fait";
  static const raisonPasConcerne = "Ça ne me concerne pas";
  static const raisonTropComplique = "C’est trop compliqué";
  static const raisonSansDire = "Je préfère ne pas dire";
  static const reponseRaison = "Merci, c’est noté.";

  static const reponseAjout = "C’est ajouté. Tu retrouves cette action dans ton plan, sur l’accueil.";
  static const reponseRetraitAnnule = "C’est remis\u{00A0}: l’action est de nouveau dans ton plan.";

  // Relances du lendemain.
  static String repriseApresAction(String prenom, String regarde, String suite) =>
      "Bonjour $prenom 👋 Hier, tu as regardé $regarde. La suite\u{00A0}: $suite.";
  static String repriseApresActionGenerique(String prenom, String objectif) =>
      "Bonjour $prenom 👋 Hier, tu as avancé sur «\u{00A0}$objectif\u{00A0}». Voici la suite\u{00A0}:";
  static String repriseRappel(String prenom) =>
      "Bonjour $prenom 👋 Tu m’as demandé de te rappeler cette action. Tu as pu avancer\u{00A0}?";
  static const dejaFait = "C’est déjà fait";
  static String notificationRepriseTitre(String nomCourtPour) => "On reprend pour $nomCourtPour\u{00A0}?";
  static String notificationRepriseCorps(String regarde) => "Hier tu as regardé $regarde. Lumo t’a gardé la suite.";
  static const notificationRepriseCorpsGenerique = "Lumo t’a gardé la suite.";

  static String filAvance(String nomCourt, int faites, int total) => faites == 1
      ? "${_majuscule(nomCourt)} avance\u{00A0}: 1 action faite sur $total. "
      : "${_majuscule(nomCourt)} avance\u{00A0}: $faites actions faites sur $total. ";
  static String fil(String prenom, String avance, String objectif) =>
      "Bonjour $prenom 👋 ${avance}Pour «\u{00A0}$objectif\u{00A0}», tu n’as encore rien commencé. "
      "On regarde une première action\u{00A0}?";
  static const pasMaintenant = "Pas maintenant";
  static const plusDActualite = "Ce n’est plus d’actualité";
  static const reponsePasMaintenant = "D’accord, on verra ça plus tard.";
  static const reponsePlusDActualite =
      "C’est noté, je ne t’en reparle plus. Tu peux changer tes objectifs depuis l’accueil, avec «\u{00A0}Modifier\u{00A0}».";
  static String notificationFilTitre(String nomCourt) => "Et $nomCourt\u{00A0}?";
  static const notificationFilCorps = "Lumo a une première action à te proposer.";

  static String evenement(String nomCourtPour) =>
      "Un événement tombe bien pour $nomCourtPour\u{00A0}: un webinaire sur les aides, à suivre depuis chez toi.";
  static const evenementOui = "Ça m’intéresse";
  static const evenementNon = "Pas pour moi";
  static const voirEvenement = "Voir l’événement";
  static const reponseEvenementNon = "D’accord, je ne te le propose plus.";
  static String notificationEvenementTitre(String nomCourtPour) => "Un événement pour $nomCourtPour";
  static const notificationEvenementCorps = "Un webinaire sur les aides, à suivre depuis chez toi.";
  static const aDistance = "À distance";

  static const notificationMarque = "1jeune1solution";
  static const notificationMaintenant = "maintenant";
  static const notificationA11y = "Notification de Lumo";

  /// Ce que lit le lecteur d'écran : l'annonce, le titre puis le corps, sans double ponctuation (« ?. »).
  static String notificationLue(String titre, String corps) =>
      [notificationA11y, titre, corps].map(_phraseTerminee).join(" ");

  static String _phraseTerminee(String phrase) {
    final texte = phrase.trim();
    return RegExp(r'[.!?…]$').hasMatch(texte) ? texte : "$texte.";
  }

  // Offres et nouvel objectif.
  static const offres = "Voici 2 offres près de chez toi\u{00A0}:";
  static const debutantAccepte = "Débutant accepté";
  static const voirToutesLesOffres = "Voir toutes les offres";
  static String objectifAbsent(String objectif) =>
      "«\u{00A0}$objectif\u{00A0}» n’est pas encore dans ton plan. Je peux l’ajouter, avec ses suggestions d’actions "
      "pour démarrer.";
  static String autresSuggestions(int nombre) =>
      nombre == 1 ? "et 1 autre suggestion d’action" : "et $nombre autres suggestions d’actions";
  static const ajouterAuPlan = "Ajouter à mon plan";
  static const nonMerci = "Non merci";
  static const reponseObjectifAjoute = "C’est ajouté. Tu retrouves cet objectif dans ton plan, sur l’accueil.";
  static const reponseObjectifRefuse = "D’accord, je n’y touche pas.";
  static const nouveau = "Nouveau";

  // Cartes de service.
  static const ouvrir = "Ouvrir";
  static String ouvrirA11y(String service) => "Ouvrir $service";
  static const cestFait = "C’est fait";
  static const dansTonPlan = "Dans ton plan";
  static const fait = "Fait";
  static const dansLApplication = "Dans l’application";
  static const conseil = "Conseil";
  static const voirOffresImmersion = "Voir les offres d’immersion";
  static const voirOffresEmploi = "Voir les offres d’emploi";
  static const voirOffresAlternance = "Voir les offres en alternance";
  static const voirOffresServiceCivique = "Voir les missions";
  static const voirEvenements = "Voir les événements";

  // Cas particuliers.
  static const vague =
      "Ça arrive à beaucoup de monde, on va y aller pas à pas. Qu’est-ce qui compte le plus pour toi en ce moment\u{00A0}?";
  static const vagueMetier = "Trouver une idée de métier";
  static const vagueFormer = "Me former";
  static const vagueArgent = "Gagner de l’argent rapidement";

  static const rien =
      "Je n’ai rien trouvé là-dessus dans les services que je connais, et je préfère ne pas inventer. "
      "Ton conseiller pourra sûrement t’aider.";
  static const ecrireConseiller = "Écrire à mon conseiller";
  static const autreQuestion = "Poser une autre question";
  static const reponseAutreQuestion = "Vas-y, je t’écoute.";

  static const horsSujet =
      "Ça, je ne sais pas faire. Je suis là pour ton orientation, ta recherche d’emploi ou de formation, tes aides "
      "et ton quotidien. Sur quoi je peux t’aider\u{00A0}?";

  static const nonEligible =
      "Le Service Militaire Adapté s’adresse aux jeunes qui vivent en Outre-mer\u{00A0}: il n’est pas ouvert à Lille. "
      "En métropole, il existe le Service Militaire Volontaire, pour les 18-25 ans.";
  static const smv =
      "Le Service Militaire Volontaire s’adresse aux 18-25 ans\u{00A0}: tu apprends un métier dans un cadre militaire.";

  static const ecranApp =
      "Avec une immersion, tu passes quelques jours en entreprise pour voir si un métier te plaît. "
      "Les offres sont dans l’application.";

  static String salut(String prenom) => "Bonjour $prenom 👋 Dis-moi ce que tu cherches.";
  static const merci = "Avec plaisir\u{00A0}!";

  static const securiteTitre = "Tu peux en parler à quelqu’un.";
  static const securiteTexte =
      "Si tu as des idées noires, appelle le 3114\u{00A0}: c’est gratuit, à toute heure, et quelqu’un t’écoute. "
      "En cas de danger immédiat, appelle le 15.";
  static const securiteAppeler3114 = "Appeler le 3114";
  static const securiteAppeler15 = "Le 15";
  static const securiteAppeler15A11y = "Appeler le 15";
  static const securiteFilSante = "Fil Santé Jeunes\u{00A0}: écoute des 12-25 ans";
  static const securiteSignature = "Message de sécurité";

  static const panneTitre = "Lumo ne répond pas pour le moment";
  static const panneTexte = "Réessaie dans un instant. Ton plan d’action reste disponible sur l’accueil.";
  static const reessayer = "Réessayer";

  // Réglages.
  static const reglagesTitre = "Lumo";
  static const reglagesChapo = "Choisis comment il t’aide à avancer.";
  static const reglagesRappels = "Ses rappels";
  static const reglagesAccueil = "Des rappels dans l’app";
  static const reglagesAccueilAide = "Une tuile en haut de l’accueil et une pastille sur l’onglet Lumo.";
  static const reglagesNotification = "Des rappels par notification";
  static const reglagesNotificationAide = "Les mêmes rappels, en notification, entre 8 h et 17 h.";
  static const reglagesFrequence = "Fréquence des rappels";
  static const reglagesFrequenceAide = "Lumo ne t’écrit jamais plus souvent.";
  static String reglagesFrequenceChoix(int parSemaine) => "$parSemaine fois par semaine au plus";
  static const reglagesConversation = "Ma conversation";
  static const reglagesCeQuIlFait = "Ce que fait Lumo";
  static const reglagesCeQuIlFaitAide = "Et ce qu’il ne fait pas.";
  static const reglagesEffacer = "Effacer ma conversation";
  static const reglagesEffacerAide = "Ton plan d’action et ton agenda ne changent pas.";
  static const effacerTitre = "Effacer ma conversation\u{00A0}?";
  static const effacerTexte =
      "Tous tes échanges avec Lumo seront supprimés. Ton plan d’action et ton agenda ne changent pas.";
  static const effacerConfirmer = "Effacer";
  static const effacerFait = "Ta conversation est effacée.";

  static const demoTitre = "Démonstration";
  static const demoLendemain = "Passer au lendemain";
  static const demoLendemainAide = "Pour montrer les rappels de Lumo sans attendre.";
  static const demoLendemainSansRappel = "Aucun rappel prévu pour ce jour-là.";
  static String demoLendemainLimite(int parSemaine) =>
      "Aucun rappel ce jour-là\u{00A0}: Lumo écrit au plus $parSemaine fois par semaine.";
  static const demoLendemainRappelsCoupes = "Aucun rappel\u{00A0}: les rappels de Lumo ne sont pas activés.";
  static const demoPanne = "Simuler une panne";
  static const demoPanneAide = "Le prochain message restera sans réponse.";

  // Essai « Albert » (07/12/2026) : ces textes ne s'affichent que dans une version compilée avec l'adresse du serveur
  // local (voir poc_assistant_albert.dart).
  static const albertActive = "Essai\u{00A0}: les réponses sont rédigées par Albert, depuis ton PC";
  static const albertCoupe = "Les réponses sont de nouveau celles de la démo";
  static const demoAlbert = "Réponses rédigées par Albert";
  static const demoAlbertAide =
      "Essai sur ton PC\u{00A0}: tes messages partent au serveur local, puis à Albert. Coupé, Lumo reprend "
      "ses réponses écrites à l’avance.";
  static const rechercheOffresEmploi = "Offres d’emploi";
  static const rechercheOffresAlternance = "Offres en alternance";
  static const rechercheServiceCivique = "Missions de service civique";
  static const rechercheImmersion = "Offres d’immersion";
  static const rechercheEvenements = "Événements";

  // Essai « Albert », suite : un avis sur son CV envoyé en photo, et un entraînement à un entretien, à l'écrit.
  static const cvChoix = "Avoir un avis sur mon CV";
  static const entretienChoix = "M’entraîner à un entretien";

  static const cvJoindre = "Envoyer une photo de mon CV";
  static const cvFenetreTitre = "Avoir un avis sur mon CV";
  static const cvFenetreTexte =
      "Envoie une photo ou une capture d’écran de ton CV\u{00A0}: je te donne des conseils pour l’améliorer.";
  static const cvFenetreEssai =
      "Essai\u{00A0}: la photo part au serveur de ton PC, puis à Albert, qui lit le texte. Ton nom, ton adresse "
      "e-mail, ton téléphone et ton adresse sont ensuite masqués, avant la rédaction des conseils.";
  static const cvFenetrePdf =
      "Les fichiers PDF et Word ne sont pas lus\u{00A0}: fais d’abord une capture d’écran de ton CV.";
  static const cvFenetrePrudence = "N’envoie que ton propre CV.";
  static const cvFenetreChoisir = "Choisir une photo";
  static const cvPhotoA11y = "Photo de mon CV";
  static const cvLecture = "Je lis ton CV…";
  static const cvTropLourd = "Cette image est trop lourde pour moi. Essaie avec une capture d’écran de ton CV.";
  static const cvPhotosIndisponibles =
      "Je n’ai pas pu ouvrir tes photos. Vérifie que l’application a le droit d’y accéder, puis réessaie.";
  static const cvAutrePhoto = "Envoyer une autre photo";
  static const cvAvisSurtitre = "Avis sur ton CV";
  static String cvConseils(int nombre) =>
      nombre == 1 ? "1 conseil pour l’améliorer" : "$nombre conseils pour l’améliorer";
  static const cvExemple = "Exemple";
  static const cvQuestion = "Une question pour le compléter";
  static const cvFinNonLue = "Ton CV est long\u{00A0}: je n’ai pas pu lire la fin.";
  static const cvEtApres = "Corrige ton CV, puis renvoie-moi une photo\u{00A0}: je te redonne mon avis.";

  /// Ce que le serveur reçoit comme contexte après un avis : une phrase fixe, jamais le contenu du CV.
  static const cvPourAlbert = "J’ai envoyé une photo de mon CV pour avoir un avis.";

  static const entretienPoste =
      "D’accord. Je joue le recruteur\u{00A0}: je te pose quelques questions, une par une, et je te donne un conseil "
      "après chaque réponse. Pour quel poste veux-tu t’entraîner\u{00A0}?";
  static const entretienPosteVide =
      "Écris le métier ou le poste que tu vises, par exemple «\u{00A0}vendeur en magasin\u{00A0}».";
  static String entretienDebut(String poste) =>
      "C’est parti\u{00A0}! Poste visé\u{00A0}: «\u{00A0}$poste\u{00A0}». Réponds comme si tu étais devant le "
      "recruteur.";
  static String entretienQuestion(int numero, int sur) => "Question $numero sur $sur";
  static const entretienPreparation = "Je prépare l’entretien…";
  static const entretienLecture = "Je lis ta réponse…";
  static const entretienArreter = "Arrêter l’entretien";
  static const entretienArrete = "D’accord, on arrête là. Tu peux reprendre un entretien quand tu veux.";
  static const entretienLabel = "Ta réponse";
  static const entretienPlaceholder = "Écris ta réponse…";
  static const entretienFini = "L’entretien est terminé. Voici ton bilan\u{00A0}:";
  static const entretienBilanSurtitre = "Bilan de ton entretien";
  static const entretienPointsForts = "Tes points forts";
  static const entretienATravailler = "À travailler";

  /// Ce que le serveur reçoit comme contexte après un entraînement.
  static String entretienPourAlbert(String poste) =>
      "J’ai fait un entraînement à un entretien pour le poste «\u{00A0}$poste\u{00A0}».";

  // Mots propres à chaque objectif du plan, pour des phrases naturelles : « ton permis », « pour ton permis ».
  static String nomCourt(String theme, String titre) => switch (theme) {
    'PAS_DE_PERMIS' => "ton permis",
    'SANTE' => "ta santé",
    'FIN_DE_MOIS' => "tes fins de mois",
    'DECOUVRIR_METIERS' => "ta découverte des métiers",
    'ENGAGER' => "ton engagement",
    'EMPLOI' => "ta recherche d’emploi",
    'FORMER' => "ta formation",
    'ALTERNANCE' => "ton alternance",
    'PAS_DE_LOGEMENT' => "ton logement",
    _ => "«\u{00A0}$titre\u{00A0}»",
  };

  // Ce que le jeune a regardé, et la suite, pour les actions du plan de la démo. Sans entrée ici, l'assistant
  // emploie une phrase plus générale.
  static const regarde = <String, String>{
    'demo-tache-178': "les aides au permis",
    'demo-tache-179': "les auto-écoles près de chez toi",
    'demo-tache-181': "le permis à 1 euro",
    'demo-tache-204': "les aides auxquelles tu as droit",
    'demo-tache-221': "la complémentaire santé",
  };

  static const suite = <String, String>{
    'demo-tache-179': "trouver une auto-école près de chez toi",
    'demo-tache-180': "demander un devis dans une auto-école",
    'demo-tache-181': "te renseigner sur le permis à 1 euro",
    'demo-tache-182': "préparer le code de la route",
    'demo-tache-183': "te préparer à l’examen du permis",
  };

  static String _majuscule(String texte) => texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);

  /// « de vendeur », « d’agent logistique » : l'élision devant une voyelle ou un h.
  static String _de(String suite) =>
      RegExp(r'^[aeiouyhàâéèêëîïôöùûü]', caseSensitive: false).hasMatch(suite) ? "d’$suite" : "de $suite";
}
