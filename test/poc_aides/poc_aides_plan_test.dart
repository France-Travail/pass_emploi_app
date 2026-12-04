import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_accueil_body.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/chargement_et_pret.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/suggestion_choisie.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/action_plan_declaration_bottom_sheet.dart';
import 'package:redux/redux.dart';

import '../dsl/app_state_dsl.dart';

const _simulateur = 'https://mes-aides.1jeune1solution.beta.gouv.fr/';
const _restos = 'https://restoducoeur.org';

ActionPlanAction _conseil(String id, {bool done = false}) {
  return ActionPlanAction(id: id, label: 'Action $id', kind: ActionPlanActionKind.advice, done: done);
}

ActionPlanAction _lien(String id, String url, {bool done = false}) {
  return ActionPlanAction(
    id: id,
    label: 'Action $id',
    kind: ActionPlanActionKind.link,
    url: url,
    serviceName: 'Service $id',
    done: done,
  );
}

ActionPlanObjective _objectif(String id, String theme, List<ActionPlanAction> actions) {
  return ActionPlanObjective(id: id, title: 'Objectif $id', theme: theme, actions: actions);
}

/// Un plan dont le simulateur (« aj ») est dans le 4e objectif : sans le frein, il n'est pas dans les 3 propositions.
ActionPlan _plan({bool simulationFaite = false, bool avecSimulateur = true}) {
  return ActionPlan(
    id: 'plan',
    greeting: '',
    objectives: [
      _objectif('1', 'DECOUVRIR_METIERS', [_conseil('a', done: true), _conseil('b')]),
      _objectif('2', 'PAS_DE_PERMIS', [_conseil('d')]),
      _objectif('3', 'SANTE', [_conseil('g')]),
      _objectif('4', 'FIN_DE_MOIS', [
        if (avecSimulateur) _lien('aj', _simulateur, done: simulationFaite),
        _lien('restos', _restos),
      ]),
    ],
  );
}

/// Le simulateur remplacé par une page vide : un test widget n'affiche pas de vraie page web.
class _FauxSimulateur extends StatelessWidget {
  const _FauxSimulateur();

  static const fermer = 'Fermer le faux simulateur';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(fermer)),
      ),
    );
  }
}

/// Un magasin qui retient ce qui lui est envoyé.
class _Magasin {
  _Magasin(AppState etat) {
    store = Store<AppState>(
      (state, dynamic action) => state,
      initialState: etat,
      middleware: [
        (Store<AppState> store, dynamic action, NextDispatcher next) {
          actions.add(action);
          next(action);
        },
      ],
    );
  }

  late final Store<AppState> store;
  final actions = <dynamic>[];
}

void main() {
  // Le plan de la démo est lu dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  final ouvrirSimulateurDOrigine = PocAidesJeunes.ouvrirSimulateur;
  final ouvrirDansLeNavigateurDOrigine = PocAidesJeunes.ouvrirDansLeNavigateur;
  var simulateursOuverts = 0;
  final liensDuNavigateur = <String>[];

  // Les plans de la démo, lus une fois pour toutes : relu pendant un test widget, le fichier ne se chargerait pas.
  late ActionPlan planDemoFranceTravail;
  late ActionPlan planDemoMissionLocale;

  setUpAll(() async {
    final demo = ModeDemoPlanAction.instance;
    demo.start(missionLocale: false);
    planDemoFranceTravail = ActionPlan.fromApiJson(await demo.planJson());
    demo.start(missionLocale: true);
    planDemoMissionLocale = ActionPlan.fromApiJson(await demo.planJson());
  });

  setUp(() {
    simulateursOuverts = 0;
    liensDuNavigateur.clear();
    PocSuggestionChoisie.instance.reinitialiser();
    PocAidesJeunes.ouvrirSimulateur = (context) {
      simulateursOuverts++;
      return Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const _FauxSimulateur()));
    };
    PocAidesJeunes.ouvrirDansLeNavigateur = (url) async {
      liensDuNavigateur.add(url);
      return true;
    };
  });

  tearDown(() {
    PocAidesJeunes.ouvrirSimulateur = ouvrirSimulateurDOrigine;
    PocAidesJeunes.ouvrirDansLeNavigateur = ouvrirDansLeNavigateurDOrigine;
    PocSuggestionChoisie.instance.reinitialiser();
  });

  void ecranDeTelephone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> afficherLePlan(WidgetTester tester, ActionPlan plan, {void Function(String)? onToggleDone}) async {
    ecranDeTelephone(tester);
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: Store<AppState>((state, action) => state, initialState: givenState()),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: InviteActionPlanSection(
                plan: plan,
                onToggleDone: onToggleDone ?? (_) {},
                onDelete: (_) {},
                onFeedback: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  Future<void> fermerLeSimulateur(WidgetTester tester) async {
    await tester.tap(find.text(_FauxSimulateur.fermer));
    await tester.pumpAndSettle();
  }

  group('dans le plan', () {
    testWidgets('la suggestion Aides Jeunes ouvre le simulateur dans l’app, pas dans le navigateur', (tester) async {
      await afficherLePlan(tester, _plan());
      await toucher(tester, find.text('Objectif 4'));

      await toucher(tester, find.text('Service aj'));

      expect(simulateursOuverts, 1);
      expect(find.text(_FauxSimulateur.fermer), findsOneWidget);
      expect(liensDuNavigateur, isEmpty);
    });

    testWidgets('un autre lien part toujours dans le navigateur, sans question au retour', (tester) async {
      await afficherLePlan(tester, _plan());
      await toucher(tester, find.text('Objectif 4'));

      await toucher(tester, find.text('Service restos'));

      expect(liensDuNavigateur, [_restos]);
      expect(simulateursOuverts, 0);
      expect(find.text(PocAidesTextes.retourTitre), findsNothing);
    });

    testWidgets('l’encart « Ta première suggestion » ouvre lui aussi le simulateur', (tester) async {
      PocSuggestionChoisie.instance.choisir('aj');
      await afficherLePlan(tester, _plan());
      final tuile = tester.widget<InviteActionPlanActionTile>(
        find.ancestor(of: find.text('Action aj'), matching: find.byType(InviteActionPlanActionTile)),
      );
      expect(tuile.miseEnAvant, isTrue);

      await toucher(tester, find.text('Service aj'));

      expect(simulateursOuverts, 1);
      expect(liensDuNavigateur, isEmpty);
    });
  });

  group('« Tu as pu faire la simulation ? », en refermant le simulateur', () {
    testWidgets('« Oui, c’est fait » coche la suggestion, comme la case à cocher', (tester) async {
      final cochees = <String>[];
      await afficherLePlan(tester, _plan(), onToggleDone: cochees.add);
      await toucher(tester, find.text('Objectif 4'));
      await toucher(tester, find.text('Service aj'));

      await fermerLeSimulateur(tester);

      expect(find.text(PocAidesTextes.retourTitre), findsOneWidget);
      // Le jeune voit de quelle suggestion il s'agit.
      expect(find.text('Action aj'), findsNWidgets(2));
      expect(cochees, isEmpty);

      await tester.tap(find.text(PocAidesTextes.retourOui));
      await tester.pumpAndSettle();

      expect(cochees, ['aj']);
      expect(find.text(PocAidesTextes.retourTitre), findsNothing);
    });

    testWidgets('« Pas encore » ne fait rien', (tester) async {
      final cochees = <String>[];
      await afficherLePlan(tester, _plan(), onToggleDone: cochees.add);
      await toucher(tester, find.text('Objectif 4'));
      await toucher(tester, find.text('Service aj'));
      await fermerLeSimulateur(tester);

      await tester.tap(find.text(PocAidesTextes.retourPasEncore));
      await tester.pumpAndSettle();

      expect(cochees, isEmpty);
      expect(find.text(PocAidesTextes.retourTitre), findsNothing);
    });

    testWidgets('la fenêtre refermée sans réponse ne coche rien', (tester) async {
      final cochees = <String>[];
      await afficherLePlan(tester, _plan(), onToggleDone: cochees.add);
      await toucher(tester, find.text('Objectif 4'));
      await toucher(tester, find.text('Service aj'));
      await fermerLeSimulateur(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(PocAidesTextes.retourTitre), findsNothing);
      expect(cochees, isEmpty);
    });

    testWidgets('une simulation déjà cochée ne pose pas la question', (tester) async {
      final cochees = <String>[];
      await afficherLePlan(tester, _plan(simulationFaite: true), onToggleDone: cochees.add);
      await toucher(tester, find.text('Objectif 4'));
      await toucher(tester, find.text('Service aj'));

      await fermerLeSimulateur(tester);

      expect(find.text(PocAidesTextes.retourTitre), findsNothing);
      expect(cochees, isEmpty);
    });
  });

  group('« Oui, c’est fait » sur l’accueil : la même règle qu’une coche', () {
    Future<_Magasin> afficherLAccueil(WidgetTester tester, AppState etat) async {
      ecranDeTelephone(tester);
      final magasin = _Magasin(etat);
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: magasin.store,
          child: MaterialApp(home: Scaffold(body: InviteAccueilBody())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      return magasin;
    }

    Future<void> faireLaSimulationPuisDireOui(WidgetTester tester, {required String objectif}) async {
      await toucher(tester, find.text(objectif));
      await toucher(tester, find.text('Aides Jeunes'));
      await fermerLeSimulateur(tester);
      await tester.tap(find.text(PocAidesTextes.retourOui));
      await tester.pumpAndSettle();
    }

    for (final missionLocale in [false, true]) {
      testWidgets(
        'démo ${missionLocale ? 'Mission Locale' : 'France Travail'} : la fenêtre de déclaration s’ouvre, rien n’est enregistré sans elle',
        (tester) async {
          final plan = missionLocale ? planDemoMissionLocale : planDemoFranceTravail;
          final connecte = missionLocale ? givenState().loggedInMiloUser() : givenState().loggedInPoleEmploiUser();
          final magasin = await afficherLAccueil(
            tester,
            connecte.withDemoMode().copyWith(actionPlanState: ActionPlanSuccessState(plan)),
          );

          await faireLaSimulationPuisDireOui(tester, objectif: 'Boucler mes fins de mois');

          expect(find.byType(ActionPlanDeclarationBottomSheet), findsOneWidget);
          expect(magasin.actions.whereType<ActionPlanToggleDoneAction>(), isEmpty);
          expect(magasin.actions.whereType<ActionPlanDeclareAction>(), isEmpty);
        },
      );
    }

    testWidgets('invité : la suggestion est cochée tout de suite', (tester) async {
      final plan = ActionPlan(
        id: 'plan',
        greeting: '',
        objectives: [
          _objectif('4', 'FIN_DE_MOIS', [
            const ActionPlanAction(
              id: 'aj',
              label: 'Je découvre l’ensemble des aides auxquelles je peux prétendre',
              kind: ActionPlanActionKind.link,
              url: _simulateur,
              serviceName: 'Aides Jeunes',
            ),
          ]),
        ],
      );
      final magasin = await afficherLAccueil(
        tester,
        givenState().loggedInUser(loginMode: LoginMode.INVITE).copyWith(actionPlanState: ActionPlanSuccessState(plan)),
      );

      await faireLaSimulationPuisDireOui(tester, objectif: 'Objectif 4');

      expect(magasin.actions.whereType<ActionPlanToggleDoneAction>().single.actionId, 'aj');
      expect(find.byType(ActionPlanDeclarationBottomSheet), findsNothing);
    });
  });

  group('« C’est prêt » : le simulateur en premier quand le jeune a du mal à boucler ses fins de mois', () {
    List<String> propositions(ActionPlan plan, [Set<QuestionnaireFrein> freins = const {}]) {
      return [for (final proposition in PocPropositionDeDepart.depuis(plan, freins: freins)) proposition.action.id];
    }

    test('sans le frein « Fin de mois difficile », l’ordre ne change pas', () {
      expect(propositions(_plan()), ['b', 'd', 'g']);
      expect(propositions(_plan(), {QuestionnaireFrein.pasDePermis, QuestionnaireFrein.sante}), ['b', 'd', 'g']);
    });

    test('avec lui, le simulateur passe en premier, puis les autres objectifs dans l’ordre, 3 au plus', () {
      expect(propositions(_plan(), {QuestionnaireFrein.finDeMois}), ['aj', 'b', 'd']);
    });

    test('simulation déjà faite, ou absente du plan : l’ordre ne change pas', () {
      expect(propositions(_plan(simulationFaite: true), {QuestionnaireFrein.finDeMois}), ['b', 'd', 'g']);
      expect(propositions(_plan(avecSimulateur: false), {QuestionnaireFrein.finDeMois}), ['b', 'd', 'g']);
    });

    test('avec le plan de la démo, France Travail comme Mission Locale', () {
      for (final plan in [planDemoFranceTravail, planDemoMissionLocale]) {
        final sans = propositions(plan);
        final avec = propositions(plan, {QuestionnaireFrein.finDeMois});

        expect(sans, isNot(contains('demo-tache-204')));
        expect(avec, ['demo-tache-204', ...sans.take(2)]);
      }
    });

    testWidgets('la page choisit d’avance le simulateur', (tester) async {
      ecranDeTelephone(tester);
      String? choisie;
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: Store<AppState>((state, action) => state, initialState: AppState.initialState()),
          child: MaterialApp(
            home: Scaffold(
              body: PocSuggestionsPretes(
                plan: _plan(),
                prenom: 'Léa',
                accompagne: true,
                freins: const {QuestionnaireFrein.finDeMois},
                onCommencer: (actionId) => choisie = actionId,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(PocOnboardingTextes.pretCommencer));
      await tester.pump(const Duration(seconds: 2));

      expect(choisie, 'aj');
    });
  });
}
