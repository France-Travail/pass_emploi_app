import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/utils/asset_bundle_extensions.dart';

// Le plan de la démo ne dépend pas des réponses. L'app n'envoie la demande de génération qu'avec une situation et au
// moins un objectif ou un frein : la situation et les objectifs du jeune fictif remplacent les étapes passées, pour la
// demande seulement.
OnboardingQuestionnaireAnswers answersForDemoGeneration(OnboardingQuestionnaireAnswers answers) {
  if (answers.canGenerateActionPlan) return answers;
  return answers.copyWith(
    situation: answers.situation ?? QuestionnaireSituation.autre,
    objectifs: answers.objectifs.isEmpty
        ? {QuestionnaireObjectif.decouvrirMetiers, QuestionnaireObjectif.engager}
        : answers.objectifs,
  );
}

// Répond à la place de l'API du plan d'action en mode démo. Coches et suppressions restent en mémoire jusqu'à la
// prochaine entrée en démo : rien n'est envoyé à un serveur.
class ModeDemoPlanAction {
  ModeDemoPlanAction._();

  static final instance = ModeDemoPlanAction._();

  static const planId = "mode-demo-plan-action";

  // L'écran de génération ne passe à l'accueil qu'après avoir vu le plan « en cours » : la démo prend le temps d'une
  // vraie génération, sinon le plan reviendrait entre deux vérifications de l'écran.
  static const generationDuration = Duration(seconds: 2);

  // Plan recopié de l'export du Grist « Référentiel pour plan d'action » (table Solutions, 05/11/2026) : les tâches
  // visibles pour un jeune de 21 ans en « Autre situation », dans l'ordre du Grist. Chaque tâche porte la thématique de
  // la démarche France Travail et la catégorie de l'action Mission Locale.
  static const _planFile = "plan_action";

  // Réponses du jeune fictif, au format de GET /jeunes/:id/questionnaire : elles rendent le questionnaire complet
  // (sous-titre et bouton « Modifier » de l'accueil) et le préremplissent quand on le rouvre.
  static const _questionnaireFile = "plan_action_questionnaire";

  static final _plan = RegExp(r'/jeunes/[^/]+/plan-action$');
  static final _task = RegExp(r'/jeunes/[^/]+/plan-action/taches/([^/]+)$');
  static final _questionnaire = RegExp(r'/jeunes/[^/]+/questionnaire$');

  bool _missionLocale = false;
  final _checkedTasks = <String, bool>{};
  final _deletedTaskIds = <String>{};
  // POC assistant IA : objectifs que le jeune ajoute à son plan en parlant à l'assistant, avec leurs tâches.
  final _objectifsAjoutes = <Map<String, dynamic>>[];
  // POC parcours métiers : tâches que le jeune ajoute depuis la fiche d'un métier, en tête de l'objectif de leur thème.
  final _tachesAjoutees = <String, List<Map<String, dynamic>>>{};
  // POC onboarding : chaque entrée en démo passe par le questionnaire, comme un jeune qui se connecte pour la première
  // fois. Le plan et les réponses n'existent qu'une fois la génération demandée.
  bool _planGenere = false;

  // Chaque entrée en démo repart du plan des captures.
  void start({required bool missionLocale}) {
    _missionLocale = missionLocale;
    _checkedTasks.clear();
    _deletedTaskIds.clear();
    _objectifsAjoutes.clear();
    _tachesAjoutees.clear();
    _planGenere = false;
  }

  /// POC « Comment ça marche ? » : le jeune a coché au moins une tâche depuis son entrée en démo. Les tâches déjà
  /// faites du plan de la démo ne comptent pas.
  bool get aCocheUneTache => _checkedTasks.values.any((done) => done);

  /// POC parcours métiers : ajoute une tâche en tête de l'objectif du thème donné (« DECOUVRIR_METIERS »), au format
  /// du fichier du plan. Si elle y est déjà, rien ne change ; si elle avait été supprimée, elle revient.
  void ajouterTache(String theme, Map<String, dynamic> tache) {
    _deletedTaskIds.remove(tache["id"]);
    final taches = _tachesAjoutees.putIfAbsent(theme, () => []);
    if (taches.any((ajoutee) => ajoutee["id"] == tache["id"])) return;
    taches.insert(0, tache);
  }

  /// POC assistant IA : remet dans le plan une tâche que le jeune avait supprimée.
  void restaurerTache(String id) => _deletedTaskIds.remove(id);

  /// POC assistant IA : ajoute un objectif au plan, au format de l'API. S'il y est déjà, seules ses tâches nouvelles
  /// s'ajoutent.
  void ajouterObjectif(Map<String, dynamic> objectif) {
    final taches = (objectif["actions"] as List).cast<Map<String, dynamic>>();
    _deletedTaskIds.removeAll([for (final tache in taches) tache["id"]]);
    for (final ajoute in _objectifsAjoutes) {
      if (ajoute["id"] != objectif["id"]) continue;
      final presentes = (ajoute["actions"] as List).cast<Map<String, dynamic>>();
      final ids = {for (final tache in presentes) tache["id"]};
      presentes.addAll([
        for (final tache in taches)
          if (!ids.contains(tache["id"])) tache,
      ]);
      return;
    }
    _objectifsAjoutes.add({
      ...objectif,
      "actions": <Map<String, dynamic>>[...taches],
    });
  }

  bool isGeneration(RequestOptions options) => options.method == "POST" && _plan.hasMatch(options.uri.path);

  /// POC onboarding : avant la génération, le plan et le questionnaire du jeune fictif sont introuvables (404).
  bool isAvantLeQuestionnaire(RequestOptions options) {
    final path = options.uri.path;
    return !_planGenere && options.method == "GET" && (_plan.hasMatch(path) || _questionnaire.hasMatch(path));
  }

  Future<Response<dynamic>?> respond(RequestOptions options) async {
    final path = options.uri.path;
    if (isGeneration(options)) _planGenere = true;
    final task = _task.firstMatch(path);
    if (task != null) {
      _updateTask(task.group(1)!, options);
      return Response(requestOptions: options, statusCode: 200);
    }
    // Le POST du bouton « Modifier » rend le même plan : comme l'API pour des objectifs inchangés, il garde les tâches
    // cochées et supprimées.
    if (_plan.hasMatch(path)) {
      return Response(
        requestOptions: options,
        data: await planJson(),
        statusCode: options.method == "POST" ? 201 : 200,
      );
    }
    if (_questionnaire.hasMatch(path)) {
      return Response(requestOptions: options, data: await _load(_questionnaireFile), statusCode: 200);
    }
    return null;
  }

  Future<Map<String, dynamic>> planJson() async {
    final plan = await _load(_planFile) as Map<String, dynamic>;
    final objectives = [...(plan["objectives"] as List).cast<Map<String, dynamic>>()];
    // POC assistant IA : un objectif ajouté se place en 2e, là où le jeune le voit sans faire défiler l'accueil.
    for (final ajoute in _objectifsAjoutes) {
      objectives.insert(objectives.isEmpty ? 0 : 1, ajoute);
    }
    // POC parcours métiers : les tâches ajoutées depuis une fiche métier passent en tête de leur objectif.
    for (final MapEntry(key: theme, value: taches) in _tachesAjoutees.entries) {
      final index = objectives.indexWhere((objective) => objective["theme"] == theme);
      if (index < 0 || taches.isEmpty) continue;
      objectives[index] = {
        ...objectives[index],
        "actions": [...taches, ...(objectives[index]["actions"] as List).cast<Map<String, dynamic>>()],
      };
    }
    return {
      "id": planId,
      "objectives": [
        for (final objective in objectives)
          if (_remainingTasks(objective).isNotEmpty)
            {
              ...objective,
              "actions": [for (final task in _remainingTasks(objective)) _taskJson(task)],
            },
      ],
    };
  }

  Future<dynamic> _load(String file) async => jsonDecode(await rootBundle.loadDemoAsset(file));

  List<Map<String, dynamic>> _remainingTasks(Map<String, dynamic> objective) {
    return [
      for (final task in (objective["actions"] as List).cast<Map<String, dynamic>>())
        if (!_deletedTaskIds.contains(task["id"])) task,
    ];
  }

  void _updateTask(String id, RequestOptions options) {
    if (options.method == "DELETE") {
      _deletedTaskIds.add(id);
      return;
    }
    final data = options.data;
    if (options.method != "PATCH" || data is! Map) return;
    final done = data["terminee"];
    if (done is bool) _checkedTasks[id] = done;
  }

  // Comme pour un vrai jeune accompagné, cocher ouvre la fenêtre de déclaration, avec la thématique de la démarche
  // France Travail ou la catégorie de l'action Mission Locale.
  Map<String, dynamic> _taskJson(Map<String, dynamic> task) {
    final categorie = task[_missionLocale ? "categorieMissionLocale" : "categorieFranceTravail"] as String?;
    return {
      for (final entry in task.entries)
        if (entry.key != "categorieMissionLocale" && entry.key != "categorieFranceTravail") entry.key: entry.value,
      "terminee": _checkedTasks[task["id"]] ?? (task["terminee"] == true),
      "declarationRequise": true,
      "categorie": ?categorie,
    };
  }
}
