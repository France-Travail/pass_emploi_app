import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

// POC « assistant IA » : ce que contient le fil de la conversation. Rien n'est enregistré ni envoyé : le fil vit en
// mémoire, le temps de la démo.

/// Ce que l'assistant sait du jeune au moment de répondre : son plan d'action et son prénom.
class PocAssistantContexte extends Equatable {
  const PocAssistantContexte({required this.plan, required this.prenom});

  factory PocAssistantContexte.depuis(AppState state) {
    final planState = state.actionPlanState;
    return PocAssistantContexte(
      plan: planState is ActionPlanSuccessState ? planState.plan : null,
      prenom: state.user()?.firstName ?? '',
    );
  }

  final ActionPlan? plan;
  final String prenom;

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
  List<Object?> get props => [plan, prenom];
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

class PocAssistantMessageIa extends PocAssistantElement {
  const PocAssistantMessageIa(super.id, {required this.texte, required this.date, this.pieces = const []});

  final String texte;
  final DateTime date;
  final List<PocAssistantPiece> pieces;
}

/// Ligne centrée qui confirme un changement dans le plan ; [actionAnnulable] propose de revenir en arrière.
class PocAssistantLigneSysteme extends PocAssistantElement {
  const PocAssistantLigneSysteme(super.id, {required this.texte, this.actionAnnulable});

  final String texte;
  final String? actionAnnulable;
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
  const PocAssistantPanne(super.id, {required this.demande});

  final String demande;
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
}

class PocAssistantChoix {
  const PocAssistantChoix(this.libelle, this.geste, {this.cible});

  final String libelle;
  final PocAssistantGeste geste;

  /// Action ou objectif concerné par le geste, s'il y en a un.
  final String? cible;
}

/// Bandeau qui imite une notification reçue le lendemain : rien n'est envoyé par le système du téléphone.
class PocAssistantNotification {
  const PocAssistantNotification({required this.titre, required this.corps});

  final String titre;
  final String corps;
}
