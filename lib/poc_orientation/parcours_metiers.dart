import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/poc_orientation/donnees_parcours.dart';
import 'package:pass_emploi_app/poc_orientation/marche_travail.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/fiche_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/mes_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/test_duel_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/test_intro_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/poc_passerelles.dart';
import 'package:pass_emploi_app/poc_orientation/rome_api_client.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

// Le parcours « Trouve des métiers faits pour toi » : ses portes d'entrée, ses données, et l'ajout au plan d'action.

// Les écrans du parcours portent un nom : « Quitter » et « Fermer » reviennent à l'écran d'où le jeune est parti
// (accueil, assistant, offres, « Mes métiers »).
const routeTestIntro = '/poc_orientation/test';
const routeTestChoix = '/poc_orientation/test/choix';
const routeTestRecherche = '/poc_orientation/test/recherche';
const routeResultat = '/poc_orientation/resultat';
const routeCeQueJaime = '/poc_orientation/ce_que_jaime';
const routeChercherMetier = '/poc_orientation/chercher';
const routeMesMetiers = '/poc_orientation/mes_metiers';
const _routesDuTest = {routeTestIntro, routeTestChoix, routeTestRecherche};
const _routesDesPropositions = {..._routesDuTest, routeResultat, routeCeQueJaime, routeChercherMetier};

void quitterLeTest(BuildContext context) {
  Navigator.of(context).popUntil((route) => !_routesDuTest.contains(route.settings.name));
}

// « Fermer » sur les métiers proposés : retour à l'écran d'où le jeune est parti chercher des idées.
void fermerLesPropositions(BuildContext context) {
  Navigator.of(context).popUntil((route) => !_routesDesPropositions.contains(route.settings.name));
}

// « Continuer avec 2 métiers » : « Mes métiers » remplace le test et les propositions, le retour mène à l'accueil.
void ouvrirMesMetiersApresLesPropositions(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MesMetiersPage.route(),
    (route) => !{..._routesDesPropositions, routeMesMetiers}.contains(route.settings.name),
  );
}

// « Mes métiers », depuis l'accueil : « Ça me tente » si le jeune a gardé des métiers, « À découvrir » sinon.
Future<void> ouvrirMesMetiers(BuildContext context) async {
  final state = StoreProvider.of<AppState>(context, listen: false).state;
  await MesPistes.instance.ouvrirSession(jeune: state.userId(), demo: state.demoState);
  if (!context.mounted) return;
  final aDecouvrir = MesPistes.instance.value.quiTentent.isEmpty;
  Navigator.push(context, MesMetiersPage.route(aDecouvrir: aDecouvrir));
}

// Ouvre la fiche d'un métier. Si le jeune répond « Pas pour moi », rend de quoi annuler son choix.
Future<RetraitAnnulable?> ouvrirLaFiche(
  BuildContext context,
  RomeMetierResume metier, {
  bool depuisUneProposition = false,
}) async {
  final avant = MesPistes.instance.value.piste(metier.code);
  final avis = await Navigator.push(
    context,
    FicheMetierPage.route(metier, depuisUneProposition: depuisUneProposition),
  );
  return avis == AvisMetier.pasPourMoi ? RetraitAnnulable(metier, avant) : null;
}

// Un métier que le jeune vient de retirer (« Pas pour moi », ou le cœur dans « Ça me tente ») : « Annuler » le remet.
// À créer avant le retrait : il note la place du métier dans la liste, pour l'y remettre.
class RetraitAnnulable {
  RetraitAnnulable(this.metier, this.avant)
    : _place = MesPistes.instance.value.pistes.indexWhere((piste) => piste.code == metier.code);

  final RomeMetierResume metier;
  final Piste? avant;
  final int _place;

  void annuler() {
    final avant = this.avant;
    if (avant == null) {
      MesPistes.instance.oublier(metier.code);
    } else {
      MesPistes.instance.remettre(avant, place: _place < 0 ? null : _place);
    }
  }
}

// Toutes les portes d'entrée mènent ici : « Avant de commencer », ou le choix où le jeune s'était arrêté.
Future<void> ouvrirLeTest(BuildContext context) async {
  final state = StoreProvider.of<AppState>(context, listen: false).state;
  await MesPistes.instance.ouvrirSession(jeune: state.userId(), demo: state.demoState);
  if (!context.mounted) return;
  final enCours = MesPistes.instance.value.testEnCours;
  Navigator.push(context, enCours != null && enCours.commence ? TestDuelPage.route(enCours) : TestIntroPage.route());
}

// Recharge les pistes du compte (ou repart de zéro en démo) dès qu'un écran du parcours s'affiche.
void chargerMesPistes(BuildContext context) => ouvrirMesPistes(context);

bool modeDemo(BuildContext context) => StoreProvider.of<AppState>(context, listen: false).state.demoState;

// Les métiers que le test peut proposer : les 1 923 de ROME 4.0 ; en démo, ceux qui ont une fiche dans la démo
// (aucun appel réseau, et chaque carte a sa vraie fiche).
Future<List<RomeMetierResume>> metiersDuReferentiel({required bool demo}) async {
  final metiers = await RomeApiClient.instance.metiersAvecRiasec();
  return demo ? metiers.where((metier) => aUneFicheDeDemo(metier.code)).toList() : metiers;
}

// Les chiffres de Lille, en démo seulement (fichier local). Un vrai compte n'a que le lien vers Data Emploi : le POC
// n'a pas l'API Marché du travail.
Future<MarcheTravail?> chargerMarche(AppState state) async {
  if (!state.demoState) return null;
  return marchePourLeJeune(state, await MarcheTravailDemo.charger());
}

// La fiche d'un métier pour sa carte. En démo, seulement s'il a sa fiche : sinon ce serait celle du boulanger.
Future<RomeFicheMetier?> ficheSiDisponible(String code, {required bool demo}) async {
  if (demo && !aUneFicheDeDemo(code)) return null;
  try {
    return await RomeApiClient.instance.ficheMetier(code);
  } catch (_) {
    return null;
  }
}

// Les métiers de chaque thème choisi dans « Ce que j'aime ». En démo, l'API simulée rend toujours le même thème : on
// prend les fiches de la démo qui citent le thème dans leurs centres d'intérêt.
Future<List<List<RomeMetierResume>>> metiersDesThemes(List<String> codes, {required bool demo}) async {
  if (!demo) return Future.wait([for (final code in codes) RomeApiClient.instance.metiersDuCentreInteret(code)]);
  final centres = await RomeApiClient.instance.centresInteret();
  final libelles = {for (final centre in centres) centre.code: centre.libelle};
  final referentiel = {for (final metier in await metiersDuReferentiel(demo: true)) metier.code: metier};
  final fiches = await Future.wait([for (final code in codesDesFichesDeDemo) RomeApiClient.instance.ficheMetier(code)]);
  return [
    for (final code in codes)
      [
        for (final fiche in fiches)
          if (fiche.centresInteret.contains(libelles[code])) referentiel[fiche.code] ?? fiche.resume,
      ],
  ];
}

// Les noms courts des thèmes choisis, pour le message au conseiller et la raison d'un métier.
List<String> nomsDesThemes(List<String> codes) => [
  for (final (code, nom) in ParcoursMetiersTextes.themes)
    if (codes.contains(code)) nom,
];

// La suggestion « Je regarde une vidéo sur le métier… », ajoutée depuis la fiche d'un métier gardé.
String idTacheVideo(String codeMetier) => 'poc-metiers-video-$codeMetier';

// L'accueil encadre la suggestion qui vient d'être ajoutée, le temps que le jeune la voie.
final tacheAjouteeAuPlan = ValueNotifier<String?>(null);

bool videoDansLePlan(AppState state, String codeMetier) {
  final plan = state.actionPlanState;
  if (plan is! ActionPlanSuccessState) return false;
  final id = idTacheVideo(codeMetier);
  return plan.plan.objectives.any((objectif) => objectif.actions.any((action) => action.id == id));
}

// En démo seulement : l'API n'a pas encore de route pour ajouter une suggestion au plan d'un jeune.
bool peutAjouterAuPlan(AppState state) => state.demoState;

void ajouterLaVideoAuPlan(BuildContext context, RomeMetierResume metier) {
  final store = StoreProvider.of<AppState>(context, listen: false);
  if (!peutAjouterAuPlan(store.state)) return;
  ModeDemoPlanAction.instance.ajouterTache('DECOUVRIR_METIERS', {
    'id': idTacheVideo(metier.code),
    'libelle': ParcoursMetiersTextes.tacheVideo(metier.libelle),
    'type': 'LIEN',
    'url': lienVideosMetier(metier),
    'nomService': ParcoursMetiersTextes.tacheVideoService,
    'terminee': false,
    'categorieFranceTravail': 'Mon (nouveau) métier',
    'categorieMissionLocale': 'Projet pro',
  });
  tacheAjouteeAuPlan.value = idTacheVideo(metier.code);
  store.dispatch(OnboardingQuestionnaireRequestAction());
}

// « Voir mon plan » : retour à l'accueil.
void revenirALAccueil(BuildContext context) => Navigator.of(context).popUntil((route) => route.isFirst);
