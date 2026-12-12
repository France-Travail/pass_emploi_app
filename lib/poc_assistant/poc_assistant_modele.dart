import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';

// POC « assistant IA » : ce que contient le fil de la conversation. Rien n'est enregistré : le fil vit en mémoire, le
// temps de la démo. Rien n'est envoyé non plus, sauf dans l'essai « Albert » (voir poc_assistant_albert.dart).

/// Ce que l'assistant sait du jeune au moment de répondre : son plan d'action, son prénom et son profil.
class PocAssistantContexte extends Equatable {
  const PocAssistantContexte({required this.plan, required this.prenom, this.profil = const PocAssistantProfil()});

  factory PocAssistantContexte.depuis(AppState state) {
    final planState = state.actionPlanState;
    return PocAssistantContexte(
      plan: planState is ActionPlanSuccessState ? planState.plan : null,
      prenom: state.user()?.firstName ?? '',
      profil: PocAssistantProfil.depuis(state),
    );
  }

  final ActionPlan? plan;
  final String prenom;

  /// Sert seulement à l'essai « Albert » : c'est tout ce que le serveur reçoit du jeune, avec ses messages.
  final PocAssistantProfil profil;

  ActionPlanAction? action(String id) => plan?.findAction(id);

  ActionPlanObjective? objectifDe(String actionId) {
    final plan = this.plan;
    if (plan == null) return null;
    final objectifId = plan.objectiveIdOf(actionId);
    return objectifId == null ? null : plan.findObjective(objectifId);
  }

  ActionPlanObjective? objectifDuTheme(String theme) {
    for (final objectif in plan?.objectives ?? const <ActionPlanObjective>[]) {
      if (objectif.theme == theme) return objectif;
    }
    return null;
  }

  @override
  List<Object?> get props => [plan, prenom, profil];
}

/// Essai « Albert » : ce qui permet de choisir les services auxquels le jeune a droit (âge, situation, structure) et
/// de chercher près de chez lui. Jamais son nom, son prénom, son e-mail ni son identifiant.
class PocAssistantProfil extends Equatable {
  const PocAssistantProfil({this.structure, this.age, this.situation, this.commune, this.departement});

  factory PocAssistantProfil.depuis(AppState state) {
    final questionnaire = state.onboardingQuestionnaireState;
    final reponses = questionnaire is OnboardingQuestionnaireSuccessState ? questionnaire.answers : null;
    final connexion = state.user()?.loginMode;
    final naissance = reponses?.dateNaissance;
    final habitation = reponses?.habitation;
    return PocAssistantProfil(
      structure: connexion.isMiLo()
          ? 'mission-locale'
          : connexion.isPe()
          ? 'france-travail'
          : null,
      age: naissance == null ? null : _age(naissance, clock.now()),
      situation: switch (reponses?.situation) {
        QuestionnaireSituation.college => 'COLLEGE',
        QuestionnaireSituation.lycee => 'LYCEE',
        QuestionnaireSituation.etudesSuperieures => 'ETUDES_SUPERIEURES',
        QuestionnaireSituation.emploi => 'EMPLOI',
        QuestionnaireSituation.autre => 'AUTRE',
        null => null,
      },
      commune: habitation?.nomCourt,
      departement: habitation?.departement,
    );
  }

  /// « france-travail » ou « mission-locale » ; null pour un jeune venu seul.
  final String? structure;
  final int? age;

  /// Code de la situation, comme dans le questionnaire envoyé à l'API (« LYCEE », « AUTRE »…).
  final String? situation;
  final String? commune;
  final String? departement;

  Map<String, dynamic> toJson() => {
    'structure': ?structure,
    'age': ?age,
    'situation': ?situation,
    'commune': ?commune,
    'departement': ?departement,
  };

  static int _age(DateTime naissance, DateTime maintenant) {
    final anniversairePasse =
        maintenant.month > naissance.month || (maintenant.month == naissance.month && maintenant.day >= naissance.day);
    return maintenant.year - naissance.year - (anniversairePasse ? 0 : 1);
  }

  @override
  List<Object?> get props => [structure, age, situation, commune, departement];
}

/// Une suggestion d'action montrée en carte : celle du plan, ou une du référentiel que le jeune peut y ajouter.
class PocAssistantService {
  const PocAssistantService({
    required this.id,
    required this.libelle,
    required this.type,
    this.nomService,
    this.url,
    this.ecran,
    this.idReferentiel,
    this.theme,
    this.titreObjectif,
  });

  factory PocAssistantService.depuisAction(ActionPlanAction action) {
    return PocAssistantService(
      id: action.id,
      libelle: action.label,
      type: action.kind,
      nomService: action.serviceName,
      url: action.url,
      ecran: action.screen,
    );
  }

  final String id;
  final String libelle;
  final ActionPlanActionKind type;
  final String? nomService;
  final String? url;
  final ActionPlanScreen? ecran;

  /// Essai « Albert » : une ligne du référentiel absente du plan de la démo. Son identifiant dans le référentiel, le
  /// thème de l'objectif où la ranger si le jeune l'ajoute à son plan, et le titre de cet objectif.
  final String? idReferentiel;
  final String? theme;
  final String? titreObjectif;
}

/// Essai « Albert » : ce que l'assistant peut chercher dans l'application.
enum PocAssistantTypeRecherche {
  offresEmploi(ActionPlanScreen.offresEmploi),
  offresAlternance(ActionPlanScreen.offresAlternance),
  offresServiceCivique(ActionPlanScreen.offresServiceCivique),
  immersion(ActionPlanScreen.offresImmersions),
  evenements(ActionPlanScreen.evenements);

  const PocAssistantTypeRecherche(this.ecran);

  /// L'écran de l'application qui fait cette recherche.
  final ActionPlanScreen ecran;
}

/// La recherche que l'assistant a préparée : celle qu'il a comprise dans la demande du jeune (essai « Albert »), ou
/// celle d'un rappel de la démo (quoi, avec quels mots, où).
class PocAssistantRechercheComprise {
  const PocAssistantRechercheComprise({
    required this.type,
    required this.motsCles,
    required this.commune,
    this.titre,
    this.description,
    this.rayonKm,
    this.publieeDepuisJours,
  });

  final PocAssistantTypeRecherche type;
  final String motsCles;
  final String commune;

  /// Lumo : le titre de la carte quand il n'est pas celui du type de recherche (« Cariste en alternance »).
  final String? titre;

  /// Lumo : la phrase sous le titre de la carte ; null = la phrase habituelle.
  final String? description;

  /// Lumo : le rayon de la recherche, quand Lumo l'a choisi (« Autour de Lille · 30 km »).
  final int? rayonKm;

  /// Lumo : seulement les offres parues depuis ce nombre de jours (« parues cette semaine » = 7). Le filtre de l'app
  /// n'accepte que 1, 3, 7, 14 ou 31.
  final int? publieeDepuisJours;
}

class PocAssistantOffre {
  const PocAssistantOffre({
    required this.id,
    required this.titre,
    required this.entreprise,
    required this.lieu,
    required this.contrat,
    required this.debutantAccepte,
  });

  final String id;
  final String titre;
  final String? entreprise;
  final String? lieu;
  final String contrat;
  final bool debutantAccepte;
}

class PocAssistantEvenement {
  const PocAssistantEvenement({
    required this.id,
    required this.titre,
    required this.debut,
    required this.fin,
    required this.aDistance,
    required this.organisateur,
  });

  final String id;
  final String titre;
  final DateTime debut;
  final DateTime fin;
  final bool aDistance;
  final String? organisateur;
}

/// « Jeudi 10 décembre · 10 h - 11 h »
String pocAssistantCreneau(PocAssistantEvenement evenement) {
  String heure(DateTime date) {
    return date.minute == 0 ? '${date.hour} h' : '${date.hour} h ${date.minute.toString().padLeft(2, '0')}';
  }

  final jour = evenement.debut.toDayOfWeekWithFullMonth();
  final jourAvecMajuscule = jour.isEmpty ? jour : jour[0].toUpperCase() + jour.substring(1);
  return '$jourAvecMajuscule · ${heure(evenement.debut)} - ${heure(evenement.fin)}';
}

/// Un objectif que l'assistant propose d'ajouter au plan, avec ses suggestions d'actions.
class PocAssistantObjectifPropose {
  const PocAssistantObjectifPropose({
    required this.id,
    required this.titre,
    required this.theme,
    required this.actions,
  });

  final String id;
  final String titre;
  final String theme;
  final List<String> actions;
}

/// Ce qui accompagne une réponse de l'assistant, sous sa bulle.
sealed class PocAssistantPiece {
  const PocAssistantPiece();
}

class PocAssistantPieceService extends PocAssistantPiece {
  const PocAssistantPieceService(this.service);

  final PocAssistantService service;
}

/// Avancement d'un objectif, tel qu'il était au moment de la réponse.
class PocAssistantPieceProgression extends PocAssistantPiece {
  const PocAssistantPieceProgression({
    required this.titre,
    required this.theme,
    required this.faites,
    required this.total,
  });

  factory PocAssistantPieceProgression.de(ActionPlanObjective objectif) {
    return PocAssistantPieceProgression(
      titre: objectif.title,
      theme: objectif.theme,
      faites: objectif.doneCount,
      total: objectif.totalCount,
    );
  }

  final String titre;
  final String theme;
  final int faites;
  final int total;
}

class PocAssistantPieceOffres extends PocAssistantPiece {
  const PocAssistantPieceOffres(this.offres);

  final List<PocAssistantOffre> offres;
}

class PocAssistantPieceEvenement extends PocAssistantPiece {
  const PocAssistantPieceEvenement(this.evenement);

  final PocAssistantEvenement evenement;
}

class PocAssistantPieceObjectif extends PocAssistantPiece {
  const PocAssistantPieceObjectif(this.objectif);

  final PocAssistantObjectifPropose objectif;
}

/// La tuile du test « Trouve des métiers faits pour toi » (POC parcours métiers, maquette A-Assistant).
class PocAssistantPieceTestMetiers extends PocAssistantPiece {
  const PocAssistantPieceTestMetiers();
}

/// Essai « Albert » : la recherche comprise par l'assistant, avec le bouton qui ouvre l'écran de l'application.
class PocAssistantPieceRecherche extends PocAssistantPiece {
  const PocAssistantPieceRecherche(this.recherche);

  final PocAssistantRechercheComprise recherche;
}

/// Essai « Albert » : un conseil sur le CV du jeune. Ce qu'il peut changer, et un exemple de formulation à reprendre.
class PocAssistantConseilCv {
  const PocAssistantConseilCv({required this.quoi, this.exemple});

  final String quoi;
  final String? exemple;
}

/// Essai « Albert » : les conseils sur le CV envoyé en photo. Le jeune corrige son CV lui-même.
class PocAssistantPieceAvisCv extends PocAssistantPiece {
  const PocAssistantPieceAvisCv({required this.conseils, this.question, this.finNonLue = false});

  final List<PocAssistantConseilCv> conseils;

  /// Une question qui aide le jeune à compléter son CV.
  final String? question;

  /// Vrai quand le CV était trop long pour être lu jusqu'au bout.
  final bool finNonLue;
}

/// Essai « Albert » : une question du recruteur, pendant l'entraînement à un entretien (« Question 2 sur 4 »).
class PocAssistantPieceQuestion extends PocAssistantPiece {
  const PocAssistantPieceQuestion({required this.numero, required this.sur, required this.texte});

  final int numero;
  final int sur;
  final String texte;
}

/// Essai « Albert » : le bilan d'un entraînement à un entretien.
class PocAssistantBilanEntretien {
  const PocAssistantBilanEntretien({required this.pointsForts, required this.aTravailler, this.encouragement});

  final String pointsForts;
  final String aTravailler;
  final String? encouragement;
}

class PocAssistantPieceBilanEntretien extends PocAssistantPiece {
  const PocAssistantPieceBilanEntretien(this.bilan);

  final PocAssistantBilanEntretien bilan;
}

/// Lumo (maquette O3) : la proposition de rappels, avec ses deux boutons. La réponse du jeune est gardée par
/// l'assistant (`rappelsRepondus`).
class PocAssistantPieceRappels extends PocAssistantPiece {
  const PocAssistantPieceRappels();
}

/// Lumo (maquettes R2 / B1) : le message de relance préparé pour une candidature restée sans réponse. Le jeune le
/// copie et l'envoie lui-même.
class PocAssistantPieceRelance extends PocAssistantPiece {
  const PocAssistantPieceRelance({required this.message, this.conseils});

  final String message;
  final String? conseils;
}

/// Lumo (maquette A1) : ce que propose une carte « Pour toi ».
enum PocAssistantTypeSuggestion { offres, relance, evenement }

/// Lumo (maquette A1) : une suggestion du carrousel « Pour toi », tirée du plan d'action et des candidatures.
class PocAssistantSuggestion {
  const PocAssistantSuggestion({
    required this.type,
    required this.surtitre,
    required this.titre,
    required this.texte,
    required this.action,
    required this.pourquoi,
    this.cible,
    this.recherche,
  });

  final PocAssistantTypeSuggestion type;
  final String surtitre;
  final String titre;
  final String texte;

  /// Le libellé du bouton principal (« Voir les offres », « Écrire la relance », « Voir l'événement »).
  final String action;

  /// Ce que répond « Pourquoi cette suggestion ? ».
  final String pourquoi;

  /// L'événement à ouvrir, pour une suggestion d'événement.
  final String? cible;

  /// La recherche à ouvrir, pour une suggestion d'offres.
  final PocAssistantRechercheComprise? recherche;
}

/// Lumo (maquettes R2 / B1) : une candidature que le jeune a déclarée dans l'application, restée sans réponse.
class PocAssistantCandidature {
  const PocAssistantCandidature({required this.entreprise, required this.poste, required this.jours});

  final String entreprise;
  final String poste;

  /// Nombre de jours depuis la candidature.
  final int jours;
}

/// Un élément du fil. [id] sert de clé d'affichage et retient l'avis donné sur une réponse.
sealed class PocAssistantElement {
  const PocAssistantElement(this.id);

  final int id;
}

class PocAssistantMessageJeune extends PocAssistantElement {
  const PocAssistantMessageJeune(super.id, {required this.texte, required this.date, this.nonEnvoye = false});

  final String texte;
  final DateTime date;
  final bool nonEnvoye;
}

/// Essai « Albert » : la photo de son CV que le jeune vient d'envoyer. Elle ne vit qu'en mémoire, comme le fil.
class PocAssistantPhotoJeune extends PocAssistantElement {
  const PocAssistantPhotoJeune(super.id, {required this.image, required this.date, this.nonEnvoye = false});

  final Uint8List image;
  final DateTime date;
  final bool nonEnvoye;
}

class PocAssistantMessageIa extends PocAssistantElement {
  const PocAssistantMessageIa(
    super.id, {
    required this.texte,
    required this.date,
    this.pieces = const [],
    this.parAlbert = false,
    this.titre,
    this.humeur,
    this.rappel = false,
    this.points = const [],
    this.sources = const [],
  });

  final String texte;
  final DateTime date;
  final List<PocAssistantPiece> pieces;

  /// Essai « Albert » : vrai si le texte a été rédigé par Albert, faux s'il était écrit à l'avance.
  final bool parAlbert;

  /// Lumo : une première ligne en gras (« Salut Paul 👋 », « C'est noté ✅ »).
  final String? titre;

  /// Lumo : la mascotte qui accompagne le message. « bonjour » se place au-dessus, les autres à gauche du texte.
  final LumoHumeur? humeur;

  /// Lumo : vrai pour un rappel que Lumo écrit de lui-même (« · Rappel » dans sa signature).
  final bool rappel;

  /// Lumo : les points clés, sous le texte.
  final List<String> points;

  /// Lumo : ce que Lumo a consulté pour répondre (lignes du référentiel, recherche de l'app). Jamais inventé.
  final List<String> sources;
}

/// Lumo (maquette A1) : le bloc « Pour toi », en tête d'un fil vide quand le jeune revient.
class PocAssistantPourToi extends PocAssistantElement {
  const PocAssistantPourToi(super.id, {required this.suggestions});

  final List<PocAssistantSuggestion> suggestions;
}

/// Ligne centrée qui confirme un changement dans le plan ; [actionAnnulable] propose de revenir en arrière.
/// [information] : la ligne informe sans rien confirmer (essai « Albert »).
class PocAssistantLigneSysteme extends PocAssistantElement {
  const PocAssistantLigneSysteme(super.id, {required this.texte, this.actionAnnulable, this.information = false});

  final String texte;
  final String? actionAnnulable;
  final bool information;
}

/// Séparateur de jour. [jour] compte les jours depuis le début de la démo (0 = le premier jour).
class PocAssistantJour extends PocAssistantElement {
  const PocAssistantJour(super.id, {required this.jour});

  final int jour;
}

/// Message de sécurité, fixe : il n'est jamais rédigé par l'assistant.
class PocAssistantMessageSecurite extends PocAssistantElement {
  const PocAssistantMessageSecurite(super.id, {required this.date});

  final DateTime date;
}

class PocAssistantPanne extends PocAssistantElement {
  const PocAssistantPanne(super.id, {required this.demande, this.photo});

  final String demande;

  /// Essai « Albert » : la photo de CV restée sans réponse. « Réessayer » la renvoie.
  final Uint8List? photo;
}

/// Ce que déclenche une réponse rapide proposée sous le fil.
enum PocAssistantGeste {
  demander,
  plusTard,
  autreChose,
  rappelDemain,
  rappelWeekEnd,
  rappelNon,
  raison,
  dejaFait,
  pasMaintenant,
  plusDActualite,
  evenementOui,
  evenementNon,
  ecrireConseiller,
  autreQuestion,
  suite,

  /// « J'ai déjà un métier en tête » : la page ouvre « Chercher un métier » (POC parcours métiers).
  metierEnTete,

  /// Essai « Albert » : la page ouvre le choix d'une photo du CV.
  avisCv,

  /// Essai « Albert » : l'entraînement à un entretien commence, ou s'arrête.
  entretien,
  arreterEntretien,

  /// Lumo : les rappels (maquettes O3, O4, R2, B1).
  rappelsNotification,
  rappelsFrequence,
  preparerRelance,
  relancePlusTard,
  pourquoiRappel,
  offresPasInteresse,
}

class PocAssistantChoix {
  const PocAssistantChoix(this.libelle, this.geste, {this.cible, this.emoji});

  final String libelle;
  final PocAssistantGeste geste;

  /// Action ou objectif concerné par le geste, s'il y en a un.
  final String? cible;

  /// Lumo (maquette O2) : l'emoji de la pastille, quand le choix est montré comme une « option de question ».
  final String? emoji;
}

/// Bandeau qui imite une notification reçue le lendemain : rien n'est envoyé par le système du téléphone.
class PocAssistantNotification {
  const PocAssistantNotification({required this.titre, required this.corps});

  final String titre;
  final String corps;
}
