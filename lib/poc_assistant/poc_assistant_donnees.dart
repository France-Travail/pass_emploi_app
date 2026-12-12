import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_evenements/demo_evenements_emploi.dart';
import 'package:pass_emploi_app/utils/asset_bundle_extensions.dart';

// POC « assistant IA » : ce que l'assistant « connaît » en démo. Tout vient des fichiers de la démo déjà embarqués
// dans l'app (plan d'action, offres, événements) : rien n'est demandé à un serveur.

/// Suggestion du référentiel absente du plan de la démo, que l'assistant propose d'y ajouter
/// (Grist « Référentiel pour plan d'action », objectif « Me former, me qualifier »).
const pocAssistantSmvId = "demo-tache-smv";
const pocAssistantSmvObjectif = <String, dynamic>{
  "id": "demo-objectif-former",
  "titre": "Me former, me qualifier",
  "theme": "FORMER",
};
const pocAssistantSmvTache = <String, dynamic>{
  "id": pocAssistantSmvId,
  "libelle": "Je me renseigne sur le Service Militaire Volontaire",
  "type": "LIEN",
  "url": "https://www.le-smv.gouv.fr/",
  "nomService": "Service Militaire Volontaire",
  "terminee": false,
  "categorieFranceTravail": "Ma formation professionnelle",
  "categorieMissionLocale": "Formation",
};

/// Objectif « Trouver un emploi », absent du plan de la démo : l'assistant propose de l'ajouter « en parlant ».
/// Suggestions d'actions reprises du même référentiel.
const pocAssistantObjectifEmploiId = "demo-objectif-emploi";
const pocAssistantObjectifEmploi = <String, dynamic>{
  "id": pocAssistantObjectifEmploiId,
  "titre": "Trouver un emploi",
  "theme": "EMPLOI",
  "actions": [
    {
      "id": "demo-tache-emploi-1",
      "libelle": "Je consulte les offres d'emploi",
      "type": "NAVIGATION",
      "ecranApp": "OFFRES_EMPLOI",
      "terminee": false,
      "categorieFranceTravail": "Mes candidatures",
      "categorieMissionLocale": "Emploi",
    },
    {
      "id": "demo-tache-emploi-2",
      "libelle": "Je crée ou je mets à jour mon CV",
      "type": "LIEN",
      "url": "https://cvdesignr.com/fr",
      "nomService": "CV Designer",
      "terminee": false,
      "categorieFranceTravail": "Mes candidatures",
      "categorieMissionLocale": "Emploi",
    },
    {
      "id": "demo-tache-emploi-3",
      "libelle": "Je me prépare à un entretien de recrutement",
      "type": "CONSEIL",
      "terminee": false,
      "categorieFranceTravail": "Mes candidatures",
      "categorieMissionLocale": "Emploi",
    },
    {
      "id": "demo-tache-emploi-4",
      "libelle": "Je recherche des entreprises pour envoyer des candidatures spontanées",
      "type": "LIEN",
      "url": "https://labonneboite.francetravail.fr/",
      "nomService": "La Bonne Boîte",
      "terminee": false,
      "categorieFranceTravail": "Mes candidatures",
      "categorieMissionLocale": "Emploi",
    },
    {
      "id": "demo-tache-emploi-5",
      "libelle": "Je crée un tableau de suivi de mes candidatures",
      "type": "CONSEIL",
      "terminee": false,
      "categorieFranceTravail": "Mes candidatures",
      "categorieMissionLocale": "Emploi",
    },
    {
      "id": "demo-tache-emploi-6",
      "libelle": "Je relance un employeur au sujet de ma candidature",
      "type": "CONSEIL",
      "terminee": false,
      "categorieFranceTravail": "Mes candidatures",
      "categorieMissionLocale": "Emploi",
    },
  ],
};

/// Essai « Albert » : une carte du référentiel absente du plan de la démo porte cet identifiant une fois ajoutée au
/// plan, et se range dans l'objectif de son thème. Sans objectif de ce thème, l'assistant en crée un.
const pocAssistantPrefixeAlbert = "albert-";
const pocAssistantPrefixeObjectifAlbert = "demo-objectif-assistant-";

// Thématique de la démarche France Travail et catégorie de l'action Mission Locale, par thème du référentiel : la
// fenêtre de déclaration en a besoin quand le jeune dit qu'il a fait l'action.
const _categoriesParTheme = <String, (String, String)>{
  "ORIENTER": ("Mon (nouveau) métier", "Projet pro"),
  "DECOUVRIR_METIERS": ("Mon (nouveau) métier", "Projet pro"),
  "STAGE_IMMERSION": ("Mon (nouveau) métier", "Projet pro"),
  "FORMER": ("Ma formation professionnelle", "Formation"),
  "ALTERNANCE": ("Ma formation professionnelle", "Formation"),
  "PAS_DE_DIPLOME": ("Ma formation professionnelle", "Formation"),
  "EMPLOI": ("Mes candidatures", "Emploi"),
  "MOBILITE_INTERNATIONALE": ("Mes candidatures", "Emploi"),
  "PEU_EXPERIENCE": ("Mes candidatures", "Emploi"),
  "ENGAGER": ("Mes candidatures", "Citoyenneté"),
  "CREER_ACTIVITE": ("Ma création ou reprise d'entreprise", "Emploi"),
  "PAS_DE_LOGEMENT": ("Mes contraintes personnelles", "Logement"),
  "SANTE": ("Mes contraintes personnelles", "Santé"),
  "HANDICAP": ("Mes contraintes personnelles", "Santé"),
};
const _categoriesParDefaut = ("Mes contraintes personnelles", "Citoyenneté");

/// Essai « Albert » : la tâche à ajouter au plan de la démo pour une carte du référentiel, au format du fichier du
/// plan ; null si la carte vient déjà du plan de la démo.
Map<String, dynamic>? pocAssistantTacheDuReferentiel(PocAssistantService service) {
  final theme = service.theme;
  if (theme == null) return null;
  final (franceTravail, missionLocale) = _categoriesParTheme[theme] ?? _categoriesParDefaut;
  final ecran = switch (service.ecran) {
    ActionPlanScreen.offresEmploi => "OFFRES_EMPLOI",
    ActionPlanScreen.offresAlternance => "OFFRES_ALTERNANCE",
    ActionPlanScreen.offresServiceCivique => "OFFRES_SERVICE_CIVIQUE",
    ActionPlanScreen.offresImmersions => "OFFRES_IMMERSIONS",
    ActionPlanScreen.evenements => "EVENEMENTS",
    null => null,
  };
  return {
    "id": service.id,
    "libelle": service.libelle,
    "type": switch (service.type) {
      ActionPlanActionKind.link => "LIEN",
      ActionPlanActionKind.app => "NAVIGATION",
      ActionPlanActionKind.advice => "CONSEIL",
    },
    "url": ?service.url,
    "ecranApp": ?ecran,
    "nomService": ?service.nomService,
    "idSolution": ?service.idReferentiel,
    "terminee": false,
    "categorieFranceTravail": franceTravail,
    "categorieMissionLocale": missionLocale,
  };
}

/// Essai « Albert » : un événement de la démo, avec ce qui sert à le retrouver quand l'assistant comprend une
/// recherche d'événements.
class PocAssistantEvenementDeDemo {
  const PocAssistantEvenementDeDemo({
    required this.evenement,
    required this.type,
    required this.enPhysique,
    required this.distanceKm,
  });

  final PocAssistantEvenement evenement;

  /// « Job dating », « Atelier », « Forum »…
  final String type;
  final bool enPhysique;

  /// Distance depuis Lille, la ville du jeune de la démo.
  final int distanceKm;
}

/// Deux offres de la démo ouvertes aux débutants, et le webinaire sur les aides au permis.
const _offresProposees = ["133BDDF", "3599356"];
const _evenementPermis = "poc-ev-32";

class PocAssistantDonnees {
  const PocAssistantDonnees({
    required this.catalogue,
    required this.offres,
    required this.evenement,
    this.evenements = const [],
  });

  static const vide = PocAssistantDonnees(catalogue: {}, offres: [], evenement: null);

  static Future<PocAssistantDonnees>? _chargement;

  /// Les fichiers ne sont lus qu'une fois.
  static Future<PocAssistantDonnees> charger() => _chargement ??= _lire(DateTime.now());

  /// Les suggestions d'actions du plan de la démo, par identifiant : l'assistant peut reproposer une action que le
  /// jeune a retirée de son plan.
  final Map<String, PocAssistantService> catalogue;
  final List<PocAssistantOffre> offres;
  final PocAssistantEvenement? evenement;

  /// Essai « Albert » : tous les événements de la démo (autour de Lille, et en ligne).
  final List<PocAssistantEvenementDeDemo> evenements;

  PocAssistantObjectifPropose get objectifEmploi {
    final actions = (pocAssistantObjectifEmploi["actions"] as List).cast<Map<String, dynamic>>();
    return PocAssistantObjectifPropose(
      id: pocAssistantObjectifEmploiId,
      titre: pocAssistantObjectifEmploi["titre"] as String,
      theme: pocAssistantObjectifEmploi["theme"] as String,
      actions: [for (final action in actions) action["libelle"] as String],
    );
  }

  static Future<PocAssistantDonnees> _lire(DateTime maintenant) async {
    final evenements = await _evenements(maintenant);
    return PocAssistantDonnees(
      catalogue: await _catalogue(),
      offres: await _offres(),
      evenement: evenements.where((demo) => demo.evenement.id == _evenementPermis).firstOrNull?.evenement,
      evenements: evenements,
    );
  }

  static Future<Map<String, PocAssistantService>> _catalogue() async {
    final services = <String, PocAssistantService>{};
    try {
      final plan = jsonDecode(await rootBundle.loadDemoAsset("plan_action")) as Map<String, dynamic>;
      for (final objectif in (plan["objectives"] as List).cast<Map<String, dynamic>>()) {
        for (final tache in (objectif["actions"] as List).cast<Map<String, dynamic>>()) {
          final action = ActionPlanAction.fromApiJson(tache);
          services[action.id] = PocAssistantService.depuisAction(action);
        }
      }
    } catch (_) {
      // Sans le fichier, l'assistant ne propose que les actions présentes dans le plan.
    }
    final smv = ActionPlanAction.fromApiJson(pocAssistantSmvTache);
    services[smv.id] = PocAssistantService.depuisAction(smv);
    return services;
  }

  static Future<List<PocAssistantOffre>> _offres() async {
    try {
      final fichier = jsonDecode(await rootBundle.loadDemoAsset("poc_offres_emploi")) as Map<String, dynamic>;
      final listes = {
        for (final offre in (fichier["offres"] as List).cast<Map<String, dynamic>>())
          (offre["liste"] as Map<String, dynamic>)["id"] as String: offre["liste"] as Map<String, dynamic>,
      };
      return [
        for (final id in _offresProposees)
          if (listes[id] case final offre?)
            PocAssistantOffre(
              id: id,
              titre: (offre["titre"] as String).replaceAll(RegExp(r'\s+'), ' ').trim(),
              entreprise: offre["nomEntreprise"] as String?,
              lieu: (offre["localisation"] as Map<String, dynamic>?)?["nom"] as String?,
              contrat: [
                (offre["typeContratLibelle"] ?? offre["typeContrat"]) as String?,
                offre["duree"] as String?,
              ].nonNulls.join(" · "),
              debutantAccepte: offre["debutantAccepte"] == true,
            ),
      ];
    } catch (_) {
      return const [];
    }
  }

  static Future<List<PocAssistantEvenementDeDemo>> _evenements(DateTime maintenant) async {
    try {
      final fichier = jsonDecode(await rootBundle.loadDemoAsset("poc_evenements_emploi")) as Map<String, dynamic>;
      return [
        for (final json in (fichier["evenements"] as List).cast<Map<String, dynamic>>())
          _evenementDeDemo(json, PocEvenementDemo.fromJson(json, maintenant)),
      ];
    } catch (_) {
      // Sans le fichier, l'assistant ne propose pas d'événement.
      return const [];
    }
  }

  static PocAssistantEvenementDeDemo _evenementDeDemo(Map<String, dynamic> json, PocEvenementDemo evenement) {
    return PocAssistantEvenementDeDemo(
      evenement: PocAssistantEvenement(
        id: evenement.id,
        titre: json["titre"] as String,
        debut: evenement.debut,
        fin: evenement.fin,
        aDistance: evenement.aDistance,
        organisateur: json["organisateur"] as String?,
      ),
      type: evenement.type,
      enPhysique: evenement.enPhysique,
      distanceKm: evenement.distanceKm,
    );
  }
}

/// Lumo (maquettes R1, R2, B1, A1) : le scénario de la démo. Une candidature que le jeune a déclarée dans
/// l'application il y a dix jours, restée sans réponse. Rien de réel : ni l'entreprise ni le poste n'existent.
const pocAssistantCandidatureDeDemo = PocAssistantCandidature(
  entreprise: 'TransLog Nord',
  poste: 'agent logistique en alternance',
  jours: 10,
);
