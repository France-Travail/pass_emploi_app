import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/accueil/accueil_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/communications/communications_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/login/profile_change_middleware.dart';
import 'package:pass_emploi_app/features/mon_suivi/mon_suivi_actions.dart';
import 'package:pass_emploi_app/features/mon_suivi/mon_suivi_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/accueil/accueil.dart';
import 'package:pass_emploi_app/models/accueil/message_informatif.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/communications.dart';
import 'package:pass_emploi_app/models/fonctionnalite.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/mon_suivi.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_loader_step.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/accueil_repository.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:pass_emploi_app/repositories/onboarding_questionnaire_repository.dart';
import 'package:pass_emploi_app/repositories/profile_change_repository.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:redux/redux.dart';

import '../../doubles/dio_mock.dart';
import '../../doubles/fixtures.dart';
import '../../doubles/mocks.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';
import '../../utils/test_setup.dart';

void main() {
  final candidat = mockUser(id: 'a', loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat);
  final demandeur = candidat.copyWith(accompagnement: Accompagnement.ftDemandeurDEmploi);
  final autreCompte = demandeur.copyWith(id: 'b');
  late FlutterSecureStorageSpy storage;
  late ProfileChangeRepository changes;

  setUp(() {
    storage = FlutterSecureStorageSpy(delay: Duration.zero);
    changes = ProfileChangeRepository(storage);
  });

  Store<AppState> session([AppState? initialState]) => Store<AppState>(
    reducer,
    initialState: initialState ?? givenState(),
    middleware: [ProfileChangeMiddleware(changes).call],
  );

  void change(Store<AppState> store, User user) => store.dispatch(UserProfileChangedAction(store.state.user()!, user));

  test('le changement de profil invalide la session MiLo même sans écran ouvert', () {
    final store = session(givenState().withSuccessSessionMiloDetails())..dispatch(LoginSuccessAction(candidat));
    expect(store.state.sessionMiloDetailsState, isA<SessionMiloDetailsSuccessState>());
    change(store, demandeur);
    expect(store.state.sessionMiloDetailsState, isA<SessionMiloDetailsNotInitializedState>());
  });

  test('le bandeau est lié au compte et persiste jusqu’à sa fermeture, une fois par transition', () async {
    final store = session()..dispatch(LoginSuccessAction(candidat));
    await Future<void>.delayed(Duration.zero);
    expect(store.state.showProfileChange, isFalse);
    change(store, demandeur);
    expect(store.state.showProfileChange, isTrue);
    expect(await changes.hasPendingChange(demandeur), isTrue);
    expect(await changes.hasPendingChange(autreCompte), isFalse);

    final restored = session()..dispatch(LoginSuccessAction(demandeur));
    await Future<void>.delayed(Duration.zero);
    expect(restored.state.showProfileChange, isTrue);
    final login = restored.state.loginState;
    restored.dispatch(DismissProfileChangeAction(demandeur));
    expect(restored.state.showProfileChange, isFalse);
    expect(restored.state.loginState, same(login));
    expect(await changes.hasPendingChange(demandeur), isFalse);

    final reopened = session()..dispatch(LoginSuccessAction(demandeur));
    await Future<void>.delayed(Duration.zero);
    expect(reopened.state.showProfileChange, isFalse);
    change(reopened, candidat);
    expect(reopened.state.showProfileChange, isTrue);
    reopened.dispatch(DismissProfileChangeAction(candidat));
    change(reopened, demandeur);
    reopened.dispatch(DismissProfileChangeAction(candidat));
    expect(reopened.state.showProfileChange, isTrue);
    expect(await changes.hasPendingChange(demandeur), isTrue);
  });

  test('un retour tardif ne peut ni afficher ni effacer le bandeau d’un autre compte', () async {
    await changes.save(demandeur);
    final store = session()
      ..dispatch(LoginSuccessAction(demandeur))
      ..dispatch(LoginSuccessAction(autreCompte))
      ..dispatch(UserProfileChangedAction(demandeur, candidat));
    await Future<void>.delayed(Duration.zero);

    expect(store.state.user(), autreCompte);
    expect(store.state.showProfileChange, isFalse);
    expect(await changes.hasPendingChange(demandeur), isTrue);
    expect(await changes.hasPendingChange(autreCompte), isFalse);
  });

  test('un changement hors des deux transitions FT efface le précédent bandeau', () async {
    final store = session()..dispatch(LoginSuccessAction(candidat));
    change(store, demandeur);
    change(store, demandeur.copyWith(accompagnement: Accompagnement.aij));
    expect(store.state.accompagnement(), Accompagnement.aij);
    expect(store.state.showProfileChange, isFalse);
    expect(await changes.hasPendingChange(demandeur), isFalse);
  });

  test('une suppression de compte retire le bandeau en attente', () async {
    final store = session()..dispatch(LoginSuccessAction(candidat));
    change(store, demandeur);
    store.dispatch(RequestLogoutAction(LogoutReason.accountSuppression));
    expect(await changes.hasPendingChange(demandeur), isFalse);
  });

  test('un changement de situation avant une reconnexion ne restaure pas l’ancien bandeau', () async {
    await changes.save(candidat);
    final store = session()..dispatch(LoginSuccessAction(demandeur));
    await Future<void>.delayed(Duration.zero);
    expect(store.state.showProfileChange, isFalse);
    expect(await storage.readAll(), isEmpty);
  });

  test('une erreur de stockage ne bloque pas la mise à jour en mémoire', () async {
    final unavailable = MockFlutterSecureStorage();
    when(() => unavailable.read(key: any(named: 'key'))).thenThrow(Exception());
    when(
      () => unavailable.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenThrow(Exception());
    changes = ProfileChangeRepository(unavailable);
    final store = session()..dispatch(LoginSuccessAction(candidat));
    change(store, demandeur);
    await Future<void>.delayed(Duration.zero);
    expect(store.state.user(), demandeur);
    expect(store.state.showProfileChange, isTrue);
  });

  test('pass emploi actualise le profil sans bandeau', () async {
    final store = session(givenState(passEmploiConfiguration()))..dispatch(LoginSuccessAction(candidat));
    change(store, demandeur);
    expect(store.state.hasMonSuivi(), isTrue);
    expect(store.state.showProfileChange, isFalse);
    expect(await storage.readAll(), isEmpty);
  });

  group('actualisation des données du profil', () {
    late TestStoreFactory factory;
    late MockMonSuiviRepository agenda;
    late MockFonctionnalitesRepository fonctionnalites;
    late MockCommunicationsRepository communications;
    late DioMock client;
    late ActionPlanRepository plans;

    setUp(() {
      agenda = MockMonSuiviRepository();
      fonctionnalites = MockFonctionnalitesRepository();
      communications = MockCommunicationsRepository();
      client = DioMock();
      plans = ActionPlanRepository(client, storage);
      factory = TestStoreFactory()
        ..profileChangeRepository = changes
        ..onboardingQuestionnaireRepository = OnboardingQuestionnaireRepository(storage)
        ..fonctionnalitesRepository = fonctionnalites
        ..monSuiviRepository = agenda
        ..communicationsRepository = communications
        ..actionPlanRepository = plans;
      when(() => agenda.getMonSuiviPoleEmploi('a', any())).thenAnswer((_) async => mockMonSuivi());
      when(() => fonctionnalites.get('a')).thenAnswer((_) async => {Fonctionnalite.planAction});
    });

    Store<AppState> withPlan(User user) {
      final state = givenState().withPlanActionFonctionnalite().copyWith(loginState: LoginSuccessState(user));
      return factory.initializeReduxStore(initialState: state);
    }

    test('un refresh identique ou un changement d’identifiant ne déclenche aucun rechargement', () async {
      final store = withPlan(candidat);
      change(store, candidat.copyWith());
      change(store, autreCompte);
      expect(store.state.user(), same(candidat));
      verifyNever(() => fonctionnalites.get(any()));
      verifyNever(() => communications.get(any()));
      expect(await storage.readAll(), isEmpty);
    });

    test('le changement recharge agenda, bandeaux et plan sans déclarer les étapes déjà cochées', () async {
      final store = withPlan(candidat);
      final suivi = mockMonSuivi(demarches: [mockDemarche()], rendezvous: [mockRendezvous()]);
      when(() => agenda.getMonSuiviPoleEmploi('a', any())).thenAnswer((_) async => suivi);
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: true));
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);

      expect(store.state.user(), demandeur);
      expect(store.state.hasMonSuivi(), isTrue);
      expect((store.state.monSuiviState as MonSuiviSuccessState).monSuivi, suivi);
      final plan = (store.state.actionPlanState as ActionPlanSuccessState).plan;
      expect(plan.doneActionIds, {'a'});
      expect(plan.findAction('b')?.declarationRequise, isTrue);
      expect(await plans.getStoredPlan(), plan);
      verify(() => communications.get('a')).called(1);
      verifyNever(
        () => client.patch<dynamic>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      );

      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: false));
      change(store, candidat);
      expect(store.state.monSuiviState, isA<MonSuiviNotInitializedState>());
      expect(store.state.actionPlanState, isA<ActionPlanLoadingState>());
      await Future<void>.delayed(Duration.zero);
      final next = (store.state.actionPlanState as ActionPlanSuccessState).plan;
      expect(next.doneActionIds, {'a'});
      expect(next.findAction('b')?.declarationRequise, isFalse);
      expect(await plans.getStoredPlan(), next);
      store.dispatch(ActionPlanDeclareAction('b', DateTime(2026), null));
      verifyNever(
        () => client.patch<dynamic>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      );
    });

    test('un échec du rafraîchissement des fonctionnalités ne bloque pas la synchronisation du plan connu', () async {
      final store = withPlan(demandeur);
      when(() => fonctionnalites.get('a')).thenAnswer((_) async => null);
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: false));
      change(store, candidat);
      await Future<void>.delayed(Duration.zero);
      expect(store.state.hasPlanAction(), isTrue);
      expect(store.state.actionPlanState, isA<ActionPlanSuccessState>());
    });

    test('un chargement tardif des fonctionnalités ne masque pas le plan du nouveau profil', () async {
      final store = withPlan(candidat);
      final previous = Completer<Set<Fonctionnalite>>();
      when(() => fonctionnalites.get('a')).thenAnswer((_) => previous.future);
      change(store, demandeur);
      when(() => fonctionnalites.get('a')).thenAnswer((_) async => {Fonctionnalite.planAction});
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: false));
      change(store, candidat);
      previous.complete({});
      await Future<void>.delayed(Duration.zero);
      expect(store.state.hasPlanAction(), isTrue);
      expect(store.state.actionPlanState, isA<ActionPlanSuccessState>());
    });

    test('le rappel suit les droits de suivi du nouveau profil et rejette une réponse tardive', () async {
      final accueil = _MockAccueilRepository();
      factory.accueilRepository = accueil;
      final pending = Completer<Accueil?>();
      when(() => accueil.getAccueilPoleEmploi('a', any(), bypassCache: true)).thenAnswer((_) => pending.future);
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: false));
      final store = withPlan(candidat);
      change(store, demandeur);
      expect(store.state.accueilState, isA<AccueilLoadingState>());
      change(store, candidat);
      pending.complete(mockAccueilPoleEmploi());
      await Future<void>.delayed(Duration.zero);
      expect(store.state.accueilState, isA<AccueilNotInitializedState>());
      verify(() => accueil.getAccueilPoleEmploi('a', any(), bypassCache: true)).called(1);
      when(() => accueil.getAccueilPoleEmploi('a', any(), bypassCache: true))
          .thenAnswer((_) async => mockAccueilPoleEmploi());
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);
      expect(store.state.accueilState, isA<AccueilSuccessState>());
      change(store, candidat);
      expect(store.state.accueilState, isA<AccueilNotInitializedState>());
      await Future<void>.delayed(Duration.zero);
    });

    test('le retrait du plan réactive l’accueil avec les données du nouveau profil', () async {
      final accueil = _MockAccueilRepository();
      factory.accueilRepository = accueil;
      when(() => accueil.getAccueilPoleEmploi('a', any(), bypassCache: true)).thenAnswer((_) async => null);
      when(() => accueil.getAccueilPoleEmploi('a', any(), bypassCache: false))
          .thenAnswer((_) async => mockAccueilPoleEmploi());
      when(() => fonctionnalites.get('a')).thenAnswer((_) async => {});
      final store = withPlan(candidat);
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);
      expect(store.state.hasPlanAction(), isFalse);
      expect(store.state.accueilState, isA<AccueilSuccessState>());
    });

    Future<Store<AppState>> editPlan() async {
      final store = withPlan(candidat);
      final plan = ActionPlan.fromApiJson(_plan(declaration: false).data!);
      await plans.savePlan(plan);
      store.dispatch(ActionPlanSuccessAction(plan));
      store.dispatch(OnboardingQuestionnaireResumeAction());
      await Future<void>.delayed(Duration.zero);
      return store;
    }

    test('le plan est actualisé à la fermeture du questionnaire si le profil a changé pendant la saisie', () async {
      final store = await editPlan();
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: true));
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => client.get<dynamic>('/jeunes/a/plan-action'));
      expect((store.state.onboardingQuestionnaireState as OnboardingQuestionnaireSuccessState).finished, isFalse);
      expect(store.state.actionPlanState, isNot(isA<ActionPlanFailureState>()));

      store.dispatch(OnboardingQuestionnaireCloseResumedAction());
      await Future<void>.delayed(Duration.zero);

      verify(() => client.get<dynamic>('/jeunes/a/plan-action')).called(1);
      expect((store.state.onboardingQuestionnaireState as OnboardingQuestionnaireSuccessState).finished, isTrue);
      final plan = (store.state.actionPlanState as ActionPlanSuccessState).plan;
      expect(plan.doneActionIds, {'a'});
      expect(plan.findAction('b')?.declarationRequise, isTrue);
      expect(await plans.getStoredPlan(), plan);
    });

    test('un changement de profil pendant la fermeture conserve la sortie et recharge le plan', () async {
      final store = await editPlan();
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: true));
      store.dispatch(OnboardingQuestionnaireCloseResumedAction());
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);

      expect((store.state.onboardingQuestionnaireState as OnboardingQuestionnaireSuccessState).finished, isTrue);
      expect(await factory.onboardingQuestionnaireRepository.isFinished(), isTrue);
      verify(() => client.get<dynamic>('/jeunes/a/plan-action')).called(1);
      final plan = (store.state.actionPlanState as ActionPlanSuccessState).plan;
      expect(plan.findAction('b')?.declarationRequise, isTrue);
      expect(await plans.getStoredPlan(), plan);
    });

    test('un changement de compte pendant la fermeture ne termine pas le questionnaire du nouveau compte', () async {
      final store = await editPlan();
      store.dispatch(OnboardingQuestionnaireCloseResumedAction());
      store.dispatch(LoginSuccessAction(autreCompte));
      await Future<void>.delayed(Duration.zero);

      expect(store.state.user(), autreCompte);
      expect((store.state.onboardingQuestionnaireState as OnboardingQuestionnaireSuccessState).finished, isFalse);
      expect(await factory.onboardingQuestionnaireRepository.isFinished(), isFalse);
      verifyNever(() => client.get<dynamic>(any()));
    });

    testWidgets('le chargement se termine si le profil change dès la première lecture du questionnaire', (
      tester,
    ) async {
      final questionnaire = MockOnboardingQuestionnaireRepository();
      final history = Completer<bool>();
      when(() => questionnaire.hasEverFinished()).thenAnswer((_) => history.future);
      factory.onboardingQuestionnaireRepository = questionnaire;
      final store = withPlan(candidat);
      const answers = OnboardingQuestionnaireAnswers(
        situation: QuestionnaireSituation.lycee,
        objectifs: {QuestionnaireObjectif.alternance},
      );
      store.dispatch(ActionPlanSuccessAction(ActionPlan.fromApiJson(_plan(declaration: false).data!)));
      store.dispatch(OnboardingQuestionnaireSuccessAction(finished: false, resumedFromApp: true, answers: answers));
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: const MaterialApp(
            home: Scaffold(body: OnboardingQuestionnaireLoaderStep(answers: answers)),
          ),
        ),
      );
      verify(() => questionnaire.hasEverFinished()).called(1);
      change(store, demandeur);
      history.complete(true);
      await tester.pumpAndSettle();
      await tester.pump(AnimationDurations.medium);
      await tester.pumpWidget(const SizedBox.shrink());

      expect(store.state.actionPlanState, isA<ActionPlanFailureState>());
      expect((store.state.onboardingQuestionnaireState as OnboardingQuestionnaireSuccessState).finished, isTrue);
      verifyNever(() => questionnaire.saveAnswers(any()));
      verifyNever(() => client.post<dynamic>(any(), data: any(named: 'data')));
    });

    test('si les fonctionnalités arrivent après la fermeture, elles déclenchent un seul chargement', () async {
      final store = await editPlan();
      final pending = Completer<Set<Fonctionnalite>>();
      when(() => fonctionnalites.get('a')).thenAnswer((_) => pending.future);
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: true));
      change(store, demandeur);
      store.dispatch(OnboardingQuestionnaireCloseResumedAction());
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => client.get<dynamic>('/jeunes/a/plan-action'));

      pending.complete({Fonctionnalite.planAction});
      await Future<void>.delayed(Duration.zero);
      verify(() => client.get<dynamic>('/jeunes/a/plan-action')).called(1);
      expect(store.state.actionPlanState, isA<ActionPlanSuccessState>());
    });

    test('la fermeture sans changement de profil conserve le plan sans requête', () async {
      final store = await editPlan();
      store.dispatch(OnboardingQuestionnaireCloseResumedAction());
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => client.get<dynamic>(any()));
      expect(store.state.actionPlanState, isA<ActionPlanSuccessState>());
    });

    test('une réponse tardive de la synchronisation différée n’écrase pas le plan du compte suivant', () async {
      final store = await editPlan();
      final response = Completer<Response<dynamic>>();
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) => response.future);
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);
      store.dispatch(OnboardingQuestionnaireCloseResumedAction());
      await Future<void>.delayed(Duration.zero);
      verify(() => client.get<dynamic>('/jeunes/a/plan-action')).called(1);

      store.dispatch(LoginSuccessAction(autreCompte));
      final otherPlan = ActionPlan.fromApiJson(_plan(declaration: false).data!);
      await plans.savePlan(otherPlan);
      store.dispatch(ActionPlanSuccessAction(otherPlan));
      response.complete(_plan(declaration: true));
      await Future<void>.delayed(Duration.zero);

      expect(store.state.user(), autreCompte);
      expect((store.state.actionPlanState as ActionPlanSuccessState).plan, otherPlan);
      expect(await plans.getStoredPlan(), otherPlan);
    });

    test('une génération interrompue libère le chargement sans écraser le questionnaire', () async {
      final state = givenState()
          .withPlanActionFonctionnalite()
          .withOnboardingQuestionnaire(finished: false)
          .copyWith(loginState: LoginSuccessState(candidat), actionPlanState: ActionPlanLoadingState());
      final store = factory.initializeReduxStore(initialState: state);
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);
      expect((store.state.onboardingQuestionnaireState as OnboardingQuestionnaireSuccessState).finished, isFalse);
      expect(store.state.actionPlanState, isA<ActionPlanFailureState>());
      verifyNever(() => client.get<dynamic>(any()));
    });

    test('les dimensions Matomo existantes reflètent le nouveau profil', () {
      final tracker = MockMatomoTracker();
      factory.matomoTracker = tracker;
      final state = givenState(configuration())
          .withPlanActionFonctionnalite()
          .copyWith(loginState: LoginSuccessState(demandeur));
      final store = factory.initializeReduxStore(initialState: state);
      change(store, candidat);
      verify(() => tracker.setDimension('matomoDimensionProduitId', 'Espace candidat FT')).called(1);
    });

    test('une réponse tardive de l’ancien profil ne remplace ni le plan ni les bandeaux ni l’agenda', () async {
      final store = withPlan(candidat);
      final suivi = Completer<MonSuivi>();
      final plan = Completer<Response<dynamic>>();
      final message = Completer<Communications>();
      when(() => agenda.getMonSuiviPoleEmploi('a', any())).thenAnswer((_) => suivi.future);
      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) => plan.future);
      when(() => communications.get('a')).thenAnswer((_) => message.future);
      change(store, demandeur);
      await Future<void>.delayed(Duration.zero);

      when(() => client.get<dynamic>('/jeunes/a/plan-action')).thenAnswer((_) async => _plan(declaration: false));
      when(() => communications.get('a')).thenAnswer((_) async => const Communications());
      store.dispatch(ActionPlanDeclarationLoadingAction('b'));
      change(store, candidat);
      store.dispatch(MonSuiviRequestAction(MonSuiviPeriod.current));
      await Future<void>.delayed(Duration.zero);

      suivi.complete(mockMonSuivi(demarches: [mockDemarche()]));
      plan.complete(_plan(declaration: true));
      message.complete(
        const Communications(
          messageInformatif: MessageInformatif(id: 1, titre: 'Ancien', contenu: ''),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(store.state.monSuiviState, isA<MonSuiviNotInitializedState>());
      expect(store.state.actionPlanDeclarationState, isA<ActionPlanDeclarationNotInitializedState>());
      expect((store.state.communicationsState as CommunicationsSuccessState).messageInformatif, isNull);
      final actuel = (store.state.actionPlanState as ActionPlanSuccessState).plan;
      expect(actuel.findAction('b')?.declarationRequise, isFalse);
      expect(await plans.getStoredPlan(), actuel);
      verify(() => agenda.getMonSuiviPoleEmploi('a', any())).called(1);
    });
  });
}

Response<Map<String, dynamic>> _plan({required bool declaration}) => Response<Map<String, dynamic>>(
  requestOptions: RequestOptions(),
  data: {
    'id': 'plan',
    'objectives': [
      {
        'id': 'objectif',
        'titre': 'Emploi',
        'actions': [
          {'id': 'a', 'libelle': 'CV', 'terminee': true},
          {'id': 'b', 'libelle': 'Entretien', 'declarationRequise': declaration},
        ],
      },
    ],
  },
);

class _MockAccueilRepository extends Mock implements AccueilRepository {}
