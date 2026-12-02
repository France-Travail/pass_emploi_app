import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/pages/login_page.dart';
import 'package:pass_emploi_app/poc_onboarding/benefices.dart';
import 'package:pass_emploi_app/poc_onboarding/chargement_et_pret.dart';
import 'package:pass_emploi_app/poc_onboarding/estimation_suggestions.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/suggestion_choisie.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

ActionPlanAction _action(String id, {bool done = false}) {
  return ActionPlanAction(id: id, label: 'Action $id', kind: ActionPlanActionKind.advice, done: done);
}

ActionPlanObjective _objectif(String id, String theme, List<ActionPlanAction> actions) {
  return ActionPlanObjective(id: id, title: 'Objectif $id', theme: theme, actions: actions);
}

final _plan = ActionPlan(
  id: 'plan',
  greeting: '',
  objectives: [
    _objectif('1', 'DECOUVRIR_METIERS', [_action('a', done: true), _action('b')]),
    _objectif('2', 'ENGAGER', [_action('c', done: true)]),
    _objectif('3', 'PAS_DE_PERMIS', [_action('d')]),
    _objectif('4', 'FIN_DE_MOIS', [_action('e'), _action('f')]),
    _objectif('5', 'SANTE', [_action('g')]),
  ],
);

Future<StoreSpy> _pump(WidgetTester tester, Widget page, {AppState? state}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final store = StoreSpy.withState(state ?? AppState.initialState());
  await tester.pumpWidget(StoreProvider<AppState>(store: store, child: MaterialApp(home: page)));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  group('compteur « N suggestions trouvées pour toi »', () {
    test('additionne les objectifs et les freins, et ne compte rien sans eux', () {
      expect(estimerNombreDeSuggestions(objectifs: {}, freins: {}), 0);
      expect(estimerNombreDeSuggestions(objectifs: {}, freins: {QuestionnaireFrein.rienNeMeBloque}), 0);
      expect(estimerNombreDeSuggestions(objectifs: {QuestionnaireObjectif.decouvrirMetiers}, freins: {}), 8);
    });

    test('retrouve les 25 suggestions de la démo avec ses objectifs et ses freins', () {
      final estimation = estimerNombreDeSuggestions(
        objectifs: {QuestionnaireObjectif.decouvrirMetiers, QuestionnaireObjectif.engager},
        freins: {QuestionnaireFrein.pasDePermis, QuestionnaireFrein.finDeMois, QuestionnaireFrein.sante},
      );

      expect(estimation, 25);
    });

    test('accorde le texte au singulier', () {
      expect(PocOnboardingTextes.compteur(1), '1 suggestion trouvée pour toi');
      expect(PocOnboardingTextes.compteur(17), '17 suggestions trouvées pour toi');
    });
  });

  group('« C’est prêt »', () {
    test('propose la 1re suggestion non faite de chaque objectif, 3 au plus', () {
      expect(PocPropositionDeDepart.depuis(_plan).map((proposition) => proposition.action.id), ['b', 'd', 'e']);
    });

    testWidgets('« Commencer par cette suggestion » rend la suggestion choisie', (tester) async {
      String? choisie;
      await _pump(
        tester,
        Scaffold(
          body: PocSuggestionsPretes(
            plan: _plan,
            prenom: 'Léa',
            accompagne: true,
            onCommencer: (actionId) => choisie = actionId,
          ),
        ),
      );

      expect(find.text(PocOnboardingTextes.pretEncartTexte), findsOneWidget);
      await tester.tap(find.text('Action d'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(PocOnboardingTextes.pretCommencer));
      await tester.pump(const Duration(seconds: 2));

      expect(choisie, 'd');
    });

    testWidgets("l'invité n'a pas l'encart sur l'agenda et le conseiller", (tester) async {
      await _pump(
        tester,
        Scaffold(body: PocSuggestionsPretes(plan: _plan, prenom: null, accompagne: false, onCommencer: (_) {})),
      );

      expect(find.text(PocOnboardingTextes.pretEncartTexte), findsNothing);
      expect(find.text(PocOnboardingTextes.pretNoteInvite), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('suggestion choisie', () {
    test("n'est reprise qu'une fois, par l'objectif qui la contient", () {
      PocSuggestionChoisie.choisir('b');

      expect(PocSuggestionChoisie.reprendreSiPresente(['a']), isNull);
      expect(PocSuggestionChoisie.reprendreSiPresente(['a', 'b']), 'b');
      expect(PocSuggestionChoisie.reprendreSiPresente(['a', 'b']), isNull);
    });

    testWidgets("l'accueil déplie l'objectif de la suggestion choisie et laisse les autres repliés", (tester) async {
      PocSuggestionChoisie.choisir('f');
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: Store<AppState>((state, action) => state, initialState: givenState()),
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: InviteActionPlanSection(
                  plan: _plan,
                  onToggleDone: (_) {},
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

      expect(find.text('Action f').hitTestable(), findsOneWidget);
      expect(find.text('Action b').hitTestable(), findsNothing);
      final tuile = tester.widget<InviteActionPlanActionTile>(
        find.ancestor(of: find.text('Action f'), matching: find.byType(InviteActionPlanActionTile)),
      );
      expect(tuile.miseEnAvant, isTrue);
    });
  });

  group('présentation (B1 à B4)', () {
    testWidgets('« Passer » termine la présentation', (tester) async {
      final store = await _pump(tester, const PocBeneficesScreen());

      await tester.tap(find.text(PocOnboardingTextes.passer));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<FirstLaunchOnboardingFinishAction>(), hasLength(1));
    });

    testWidgets('« Continuer » fait défiler les 4 pages, puis termine', (tester) async {
      final store = await _pump(tester, const PocBeneficesScreen());

      for (final titre in [
        PocOnboardingTextes.benefice2Surligne,
        PocOnboardingTextes.benefice3Surligne,
        PocOnboardingTextes.benefice4Surligne,
      ]) {
        await tester.tap(find.text(Strings.continueLabel));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(RegExp(RegExp.escape(titre))), findsOneWidget);
      }
      expect(find.text(PocOnboardingTextes.passer), findsNothing);
      expect(store.dispatchedActions.whereType<FirstLaunchOnboardingFinishAction>(), isEmpty);

      await tester.tap(find.text(Strings.continueLabel));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<FirstLaunchOnboardingFinishAction>(), hasLength(1));
    });
  });

  group('« Tu commences comment ? »', () {
    testWidgets("« Je n'ai pas de conseiller » crée le compte invité", (tester) async {
      final store = await _pump(tester, const LoginPage());

      await tester.ensureVisible(find.text(PocOnboardingTextes.connexionSansConseiller));
      await tester.tap(find.text(PocOnboardingTextes.connexionSansConseiller));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.INVITE);
    });

    testWidgets("« J'ai un conseiller » ouvre « Choisis ton organisme », qui connecte avec France Travail", (
      tester,
    ) async {
      final store = await _pump(tester, const LoginPage());

      await tester.ensureVisible(find.text(PocOnboardingTextes.connexionAvecConseiller));
      await tester.tap(find.text(PocOnboardingTextes.connexionAvecConseiller));
      await tester.pumpAndSettle();
      expect(find.text(PocOnboardingTextes.organismeTitre), findsOneWidget);
      expect(find.text(PocOnboardingTextes.organismeDescription), findsOneWidget);
      expect(find.text(Strings.loginBottomSeetMissionLocaleButton), findsOneWidget);

      await tester.tap(find.text(Strings.loginBottomSeetFranceTravailButton));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      expect(find.text(PocOnboardingTextes.organismeTitre), findsNothing);
      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.POLE_EMPLOI);
    });

    testWidgets("la page garde les informations légales et la mention d'accessibilité", (tester) async {
      await _pump(tester, const LoginPage());

      expect(find.text(Strings.legalInformation), findsOneWidget);
      expect(find.text(Strings.accessibilityPartiallyConform), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
