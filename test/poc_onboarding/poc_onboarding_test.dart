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

ActionPlan _planAvecF({required bool done}) {
  return ActionPlan(
    id: 'plan',
    greeting: '',
    objectives: [
      for (final objectif in _plan.objectives)
        objectif.id == '4' ? _objectif('4', 'FIN_DE_MOIS', [_action('e'), _action('f', done: done)]) : objectif,
    ],
  );
}

InviteActionPlanActionTile _tuile(WidgetTester tester, String actionId) {
  return tester.widget<InviteActionPlanActionTile>(
    find.ancestor(of: find.text('Action $actionId'), matching: find.byType(InviteActionPlanActionTile)),
  );
}

Future<void> _pumpPlan(WidgetTester tester, ActionPlan plan, {void Function(String)? onDelete}) async {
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
              plan: plan,
              onToggleDone: (_) {},
              onDelete: onDelete ?? (_) {},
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

Future<StoreSpy> _pump(WidgetTester tester, Widget page, {AppState? state}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final store = StoreSpy.withState(state ?? AppState.initialState());
  await tester.pumpWidget(
    StoreProvider<AppState>(
      store: store,
      child: MaterialApp(home: page),
    ),
  );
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
        Scaffold(
          body: PocSuggestionsPretes(plan: _plan, prenom: null, accompagne: false, onCommencer: (_) {}),
        ),
      );

      expect(find.text(PocOnboardingTextes.pretEncartTexte), findsNothing);
      expect(find.text(PocOnboardingTextes.pretNoteInvite), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('suggestion choisie (encart « Ta première suggestion »)', () {
    final choisie = PocSuggestionChoisie.instance;
    setUp(choisie.reinitialiser);
    tearDown(choisie.reinitialiser);

    test("n'est montrée en arrivant du questionnaire qu'une fois, mais reste la première suggestion", () {
      choisie.choisir('b');

      expect(choisie.arriveeSiPresente(['a']), isNull);
      expect(choisie.arriveeSiPresente(['a', 'b']), 'b');
      expect(choisie.arriveeSiPresente(['a', 'b']), isNull);
      expect(choisie.value, 'b');
    });

    test('est gardée sur le téléphone, relue au démarrage, puis effacée quand elle est oubliée', () async {
      final stockage = FlutterSecureStorageSpy(delay: Duration.zero);
      await choisie.utiliser(stockage, modeDemo: () => false);
      choisie.choisir('f');
      await Future<void>.delayed(Duration.zero);

      choisie.reinitialiser();
      await choisie.utiliser(stockage, modeDemo: () => false);
      expect(choisie.value, 'f');

      choisie.oublier('autre');
      expect(choisie.value, 'f');
      choisie.oublier('f');
      await Future<void>.delayed(Duration.zero);
      expect(choisie.value, isNull);
      expect(await stockage.readAll(), isEmpty);
    });

    test("en démo, n'écrit rien sur le téléphone", () async {
      final stockage = FlutterSecureStorageSpy(delay: Duration.zero);
      await choisie.utiliser(stockage, modeDemo: () => true);

      choisie.choisir('f');
      await Future<void>.delayed(Duration.zero);

      expect(choisie.value, 'f');
      expect(await stockage.readAll(), isEmpty);
    });

    testWidgets("l'accueil déplie l'objectif de la suggestion choisie, avec l'encart, et laisse les autres repliés", (
      tester,
    ) async {
      choisie.choisir('f');
      await _pumpPlan(tester, _plan);

      expect(find.text('Action f').hitTestable(), findsOneWidget);
      expect(find.text('Action b').hitTestable(), findsNothing);
      expect(find.text('Action g').hitTestable(), findsNothing);
      expect(_tuile(tester, 'f').miseEnAvant, isTrue);
      expect(_tuile(tester, 'e').miseEnAvant, isFalse);
      expect(find.text(PocOnboardingTextes.premiereSuggestion.toUpperCase()), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('^${RegExp.escape('${PocOnboardingTextes.premiereSuggestion}, Action f')}')),
        findsOneWidget,
      );
    });

    testWidgets("l'encart reste sur un nouvel accueil, puis disparaît pour de bon une fois la suggestion cochée", (
      tester,
    ) async {
      choisie.choisir('f');
      await _pumpPlan(tester, _plan);
      await tester.pumpWidget(const SizedBox());

      // Nouvel accueil (app relancée, par exemple) : l'encart est toujours là, sans arriver du questionnaire.
      await _pumpPlan(tester, _plan);
      expect(_tuile(tester, 'f').miseEnAvant, isTrue);

      await _pumpPlan(tester, _planAvecF(done: true));
      await tester.pumpAndSettle();
      expect(choisie.value, isNull);
      expect(find.text(PocOnboardingTextes.premiereSuggestion.toUpperCase()), findsNothing);

      // Décochée ensuite : c'est une suggestion comme les autres.
      await _pumpPlan(tester, _planAvecF(done: false));
      expect(_tuile(tester, 'f').miseEnAvant, isFalse);
    });

    testWidgets('supprimer la suggestion choisie retire son encart', (tester) async {
      String? supprimee;
      choisie.choisir('f');
      await _pumpPlan(tester, _plan, onDelete: (id) => supprimee = id);

      await tester.tap(find.byTooltip(Strings.inviteAccueilDeleteActionA11y('Action f')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.suppressionLabel));
      await tester.pumpAndSettle();

      expect(supprimee, 'f');
      expect(choisie.value, isNull);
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

  group('page de connexion classique (maquette « L - Login · Choisis un compte »)', () {
    testWidgets('montre le titre de la maquette et les deux organismes, sans « Tu commences comment ? »', (
      tester,
    ) async {
      await _pump(tester, const LoginPage());

      expect(find.text(PocOnboardingTextes.connexionTitre), findsOneWidget);
      expect(find.text(Strings.loginChooseAccountTitle), findsNothing);
      expect(find.text(Strings.loginChooseAccountDescription), findsOneWidget);
      expect(find.text(Strings.loginBottomSeetFranceTravailButton), findsOneWidget);
      expect(find.text(Strings.loginBottomSeetMissionLocaleButton), findsOneWidget);
      expect(find.text(Strings.loginNoAccountLabel), findsOneWidget);
      expect(find.text(Strings.legalInformation), findsOneWidget);
      expect(find.text(Strings.accessibilityPartiallyConform), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('« France Travail » connecte directement, sans fenêtre intermédiaire', (tester) async {
      final store = await _pump(tester, const LoginPage());

      await tester.tap(find.text(Strings.loginBottomSeetFranceTravailButton));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.POLE_EMPLOI);
    });

    testWidgets('« Mission Locale » connecte directement', (tester) async {
      final store = await _pump(tester, const LoginPage());

      await tester.tap(find.text(Strings.loginBottomSeetMissionLocaleButton));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.MILO);
    });

    testWidgets("« C'est parti, sans compte » crée le compte invité", (tester) async {
      final store = await _pump(tester, const LoginPage());

      await tester.ensureVisible(find.text(Strings.loginInviteActionCta));
      await tester.tap(find.text(Strings.loginInviteActionCta));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.INVITE);
    });

    testWidgets('tient sur un petit écran avec le texte agrandi, sans débordement', (tester) async {
      tester.view.physicalSize = const Size(320, 568) * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: StoreSpy.withState(AppState.initialState()),
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(Strings.accessibilityPartiallyConform));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
