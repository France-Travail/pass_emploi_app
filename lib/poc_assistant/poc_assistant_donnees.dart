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

/// Deux offres de la démo ouvertes aux débutants, et le webinaire sur les aides au permis.
const _offresProposees = ["133BDDF", "3599356"];
const _evenementPermis = "poc-ev-32";

class PocAssistantDonnees {
  const PocAssistantDonnees({required this.catalogue, required this.offres, required this.evenement});

  static const vide = PocAssistantDonnees(catalogue: {}, offres: [], evenement: null);

  static Future<PocAssistantDonnees>? _chargement;

  /// Les fichiers ne sont lus qu'une fois.
  static Future<PocAssistantDonnees> charger() => _chargement ??= _lire(DateTime.now());

  /// Les suggestions d'actions du plan de la démo, par identifiant : l'assistant peut reproposer une action que le
  /// jeune a retirée de son plan.
  final Map<String, PocAssistantService> catalogue;
  final List<PocAssistantOffre> offres;
  final PocAssistantEvenement? evenement;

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
    return PocAssistantDonnees(
      catalogue: await _catalogue(),
      offres: await _offres(),
      evenement: await _evenement(maintenant),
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

  static Future<PocAssistantEvenement?> _evenement(DateTime maintenant) async {
    try {
      final fichier = jsonDecode(await rootBundle.loadDemoAsset("poc_evenements_emploi")) as Map<String, dynamic>;
      for (final json in (fichier["evenements"] as List).cast<Map<String, dynamic>>()) {
        if (json["id"] != _evenementPermis) continue;
        final evenement = PocEvenementDemo.fromJson(json, maintenant);
        return PocAssistantEvenement(
          id: evenement.id,
          titre: json["titre"] as String,
          debut: evenement.debut,
          fin: evenement.fin,
          aDistance: evenement.aDistance,
          organisateur: json["organisateur"] as String?,
        );
      }
    } catch (_) {
      // Sans le fichier, l'assistant ne propose pas d'événement.
    }
    return null;
  }
}
