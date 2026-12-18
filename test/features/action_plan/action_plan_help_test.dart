import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_middleware.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_middleware.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:redux/redux.dart';

import '../../doubles/dio_mock.dart';
import '../../doubles/mocks.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  const plan = ActionPlan(
    id: 'plan',
    greeting: '',
    objectives: [
      ActionPlanObjective(
        id: 'objectif',
        title: 'Permis',
        theme: 'PERMIS',
        actions: [
          ActionPlanAction(id: 'a', label: 'Auto-école', kind: ActionPlanActionKind.advice),
          ActionPlanAction(id: 'b', label: 'Code', kind: ActionPlanActionKind.advice, declarationRequise: true),
        ],
      ),
    ],
  );
  final guest = givenState().loggedInUser(loginMode: LoginMode.INVITE);
  final connected = givenState().loggedInMiloUser();
  late FlutterSecureStorageSpy preferences;
  late DioMock client;
  late ActionPlanRepository repository;
  setUp(() {
    preferences = FlutterSecureStorageSpy(delay: Duration.zero);
    client = DioMock();
    repository = ActionPlanRepository(client, preferences);
  });

  Store<AppState> session(AppState state) => Store<AppState>(
    reducer,
    initialState: state,
    middleware: [ActionPlanMiddleware(repository).call],
  );

  bool visible(Store<AppState> store) => (store.state.actionPlanState as ActionPlanSuccessState).showHelp;

  group('historique de la première coche en fin de session', () {
    final demo = givenState().loggedInUser(loginMode: LoginMode.DEMO_MILO);
    for (final (label, profile, action, reset) in [
      ('rattachement invité', guest, RepriseCompteInviteSuccessAction(), true),
      ('déconnexion invité', guest, RequestLogoutAction(LogoutReason.userLogout), true),
      ('déconnexion démo', demo, RequestLogoutAction(LogoutReason.userLogout), true),
      ('suppression du compte accompagné', connected, RequestLogoutAction(LogoutReason.accountSuppression), true),
      ('déconnexion du compte accompagné', connected, RequestLogoutAction(LogoutReason.userLogout), false),
      ('session expirée du compte accompagné', connected, RequestLogoutAction(LogoutReason.apiResponse401), false),
    ]) {
      test(label, () async {
        when(() => client.patch<dynamic>(any(), data: any(named: 'data'))).thenAnswer((_) async => DioFakeResponse());
        await repository.savePlan(plan);
        final store = session(profile.withActionPlanSuccess(plan));
        Future<bool> toggleAndReadHelp() async {
          final before = store.state.actionPlanState;
          final updated = store.onChange.firstWhere((s) => s.actionPlanState != before);
          store.dispatch(ActionPlanToggleDoneAction('a'));
          final state = await updated;
          return (state.actionPlanState as ActionPlanSuccessState).showHelp;
        }

        expect(await toggleAndReadHelp(), isFalse);
        expect(await toggleAndReadHelp(), isFalse);
        store.dispatch(action);
        final next = session(profile.withActionPlanSuccess(plan));
        final updated = next.onChange.firstWhere(
          (s) => (s.actionPlanState as ActionPlanSuccessState).plan.objectives.single.feedbackGiven,
        );
        next.dispatch(ActionPlanFeedbackAction('objectif'));
        await updated;
        expect(visible(next), reset);
      });
    }
  });

  group('historique indisponible', () {
    test('une lecture en échec conserve la visibilité déduite des tâches du plan', () async {
      final storage = MockFlutterSecureStorage();
      when(() => storage.read(key: any(named: 'key'))).thenThrow(Exception());
      final repository = ActionPlanRepository(client, storage);
      expect(await repository.shouldShowHelp('profil', checked: false), isTrue);
      expect(await repository.shouldShowHelp('profil', checked: true), isFalse);
    });

    test('une écriture en échec ne fait pas réapparaître l’aide sur un plan déjà coché', () async {
      final storage = MockFlutterSecureStorage();
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenThrow(Exception());
      final repository = ActionPlanRepository(client, storage);
      expect(await repository.shouldShowHelp('profil', checked: true), isFalse);
    });
  });

  Future<Store<AppState>> loginGuest({bool restored = true}) async {
    final store = Store<AppState>(
      reducer,
      initialState: givenState(),
      middleware: [
        OnboardingQuestionnaireMiddleware(MockOnboardingQuestionnaireRepository(), repository).call,
        ActionPlanMiddleware(repository).call,
      ],
    );
    if (!restored) store.dispatch(LoginLoadingAction());
    final loaded = store.onChange.firstWhere(
      (s) => s.onboardingQuestionnaireState is OnboardingQuestionnaireSuccessState,
    );
    store.dispatch(LoginSuccessAction(guest.user()!));
    await loaded;
    return store;
  }

  test('une tâche cochée puis supprimée avant mise à jour est reprise avec la session invitée', () async {
    await repository.savePlan(plan.toggleDone('a'));
    await repository.deleteAction('a');
    final store = await loginGuest();
    final ready = store.onChange.firstWhere((s) => s.actionPlanState is ActionPlanSuccessState);
    store.dispatch(ActionPlanRequestAction());
    await ready;
    expect((store.state.actionPlanState as ActionPlanSuccessState).plan.doneActionIds, isEmpty);
    expect(visible(store), isFalse);
  });

  test('le plan invité régénéré sans restaurer son ancien objectif garde la première coche', () async {
    await repository.savePlan(plan.toggleDone('a'));
    final store = await loginGuest();
    when(() => client.post<dynamic>(any(), data: any(named: 'data'))).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(path: '/plan-action'),
        data: {
          'id': 'nouveau',
          'objectives': [
            {
              'id': 'autre',
              'titre': 'Emploi',
              'theme': 'EMPLOI',
              'actions': [
                {'id': 'c', 'libelle': 'CV', 'type': 'CONSEIL'},
              ],
            },
          ],
        },
      ),
    );
    final ready = store.onChange.firstWhere((s) => s.actionPlanState is ActionPlanSuccessState);
    store.dispatch(
      ActionPlanGenerateAction(
        const OnboardingQuestionnaireAnswers(
          situation: QuestionnaireSituation.lycee,
          objectifs: {QuestionnaireObjectif.emploi},
        ),
      ),
    );
    await ready;
    expect((store.state.actionPlanState as ActionPlanSuccessState).plan.doneActionIds, isEmpty);
    expect(visible(store), isFalse);
  });

  test('une nouvelle connexion invitée ignore l’ancien cache même après redémarrage', () async {
    await repository.savePlan(plan.toggleDone('a'));
    await repository.deleteAction('a');
    await loginGuest(restored: false);
    final store = await loginGuest();
    await store.publishActionPlan(repository, guest.user(), plan);
    expect(visible(store), isTrue);
  });

  test('un historique orphelin ou provenant de la démo ne compte pas comme une coche', () async {
    for (final demo in [false, true]) {
      preferences.reset();
      await preferences.write(key: 'actionPlanDoneActionIds', value: '["supprimée"]');
      if (demo) {
        await repository.savePlan(const ActionPlan(id: ModeDemoPlanAction.planId, greeting: '', objectives: []));
      }
      final store = await loginGuest();
      await store.publishActionPlan(repository, guest.user(), plan);
      expect(visible(store), isTrue);
    }
  });

  test('la clé de stockage utilise une empreinte stable du mode et de l’identifiant', () async {
    final user = connected.user()!.copyWith(id: 'identifiant-utilisateur');
    final store = session(connected.copyWith(loginState: LoginSuccessState(user)));
    await store.publishActionPlan(repository, user, plan.toggleDone('a'));
    final key = (await preferences.readAll()).keys.single;
    expect(key, matches(RegExp(r'^actionPlanFirstCheck_[a-f0-9]{64}$')));
    expect(key, isNot(contains(user.id)));
    expect(key, isNot(contains(user.loginMode.name)));
    await store.publishActionPlan(ActionPlanRepository(client, preferences), user, plan);
    expect(visible(store), isFalse);
  });

  test('une ancienne coche masque même après décochage, régénération, déconnexion et relance', () async {
    final store = session(connected);
    await store.publishActionPlan(repository, connected.user(), plan.toggleDone('b'));
    expect(visible(store), isFalse);
    await store.publishActionPlan(repository, connected.user(), plan);
    expect(visible(store), isFalse);

    store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
    await repository.clear();
    repository = ActionPlanRepository(client, preferences);
    final next = session(connected);
    await next.publishActionPlan(repository, connected.user(), plan);
    expect(visible(next), isFalse);

    final otherUser = connected.user()!.copyWith(id: 'autre');
    final other = session(connected.copyWith(loginState: LoginSuccessState(otherUser)));
    await other.publishActionPlan(repository, otherUser, plan);
    expect(visible(other), isTrue);
    await other.publishActionPlan(repository, connected.user(), plan.toggleDone('a'));
    expect(visible(other), isTrue);
  });

  test('un plan vide tardif ne remplace pas le plan du nouveau compte', () async {
    final store = session(connected);
    final owner = store.state.user()!;
    final next = owner.copyWith(id: 'autre');
    store.dispatch(LoginSuccessAction(next));
    await store.publishActionPlan(repository, next, plan);
    final current = store.state.actionPlanState;
    const empty = ActionPlan(id: 'vide', greeting: '', objectives: []);
    await store.publishActionPlan(repository, owner, empty);
    expect(store.state.actionPlanState, same(current));
    await store.publishActionPlan(repository, null, empty);
    expect(store.state.actionPlanState, same(current));
    await store.publishActionPlan(repository, next, empty);
    expect(store.state.actionPlanState, ActionPlanSuccessState(empty));
  });

  test('un changement de compte pendant la lecture du témoin écarte la réponse tardive', () async {
    final store = session(connected);
    final owner = store.state.user()!;
    final pending = Completer<bool>();
    final delayed = MockActionPlanRepository();
    when(() => delayed.shouldShowHelp(any(), checked: false)).thenAnswer((_) => pending.future);
    final publication = store.publishActionPlan(delayed, owner, plan);
    final next = owner.copyWith(id: 'autre');
    store.dispatch(LoginSuccessAction(next));
    await store.publishActionPlan(repository, next, plan.toggleDone('b'));
    final current = store.state.actionPlanState;
    pending.complete(true);
    await publication;
    expect(store.state.actionPlanState, same(current));
  });

  test('une déconnexion pendant la publication du plan ne valide pas la déclaration dans le compte suivant', () async {
    final delayed = MockActionPlanRepository();
    final pending = Completer<bool>();
    when(() => delayed.toggleDone('b')).thenAnswer((_) async => plan.toggleDone('b'));
    when(() => delayed.shouldShowHelp(any(), checked: true)).thenAnswer((_) => pending.future);
    final store = Store<AppState>(
      reducer,
      initialState: connected.withActionPlanSuccess(plan),
      middleware: [ActionPlanMiddleware(delayed).call],
    );
    store.dispatch(ActionPlanDeclareAction('b', DateTime(2026, 12, 17), null));
    await untilCalled(() => delayed.shouldShowHelp(any(), checked: true));
    store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
    store.dispatch(LoginSuccessAction(guest.user()!));
    pending.complete(false);
    await Future<void>.delayed(Duration.zero);
    expect(store.state.actionPlanDeclarationState, isA<ActionPlanDeclarationNotInitializedState>());
    expect(store.state.actionPlanState, isA<ActionPlanNotInitializedState>());
  });

  test('une coche invitée ne se transmet ni au compte connecté ni à un invité recréé', () async {
    final store = session(guest);
    await store.publishActionPlan(repository, guest.user(), plan.toggleDone('a'));
    expect(visible(store), isFalse);

    final user = connected.user()!.copyWith(id: guest.userId());
    final other = session(connected.copyWith(loginState: LoginSuccessState(user)));
    await other.publishActionPlan(repository, user, plan);
    expect(visible(other), isTrue);

    store.dispatch(RequestLogoutAction(LogoutReason.accountSuppression));
    final next = session(guest);
    await next.publishActionPlan(repository, guest.user(), plan);
    expect(visible(next), isTrue);
  });

  test('suppression et avis sur un objectif ne comptent pas comme une coche', () async {
    final store = session(guest);
    await repository.savePlan(plan);
    await store.publishActionPlan(repository, guest.user(), plan);
    final deleted = store.onChange.firstWhere(
      (s) => (s.actionPlanState as ActionPlanSuccessState).plan.findAction('a') == null,
    );
    store.dispatch(ActionPlanDeleteAction('a'));
    await deleted;
    expect(visible(store), isTrue);
    final feedback = store.onChange.firstWhere(
      (s) => (s.actionPlanState as ActionPlanSuccessState).plan.objectives.single.feedbackGiven,
    );
    store.dispatch(ActionPlanFeedbackAction('objectif'));
    await feedback;
    expect(visible(store), isTrue);
  });

  test('une déclaration annulée ou refusée laisse l’aide, sa validation la retire', () async {
    final store = session(connected);
    await repository.savePlan(plan);
    await store.publishActionPlan(repository, connected.user(), plan);
    store.dispatch(ActionPlanDeclarationResetAction());
    expect(visible(store), isTrue);
    final request = ActionPlanDeclareAction('b', DateTime(2026, 12, 17), null);
    when(() => client.patch<dynamic>(any(), data: any(named: 'data'))).thenThrow(Exception());
    final rejected = store.onChange.firstWhere(
      (s) => s.actionPlanDeclarationState is ActionPlanDeclarationFailureState,
    );
    store.dispatch(request);
    await rejected;
    expect(visible(store), isTrue);

    when(() => client.patch<dynamic>(any(), data: any(named: 'data'))).thenAnswer((_) async => DioFakeResponse());
    final done = store.onChange.firstWhere((s) => s.actionPlanDeclarationState is ActionPlanDeclarationSuccessState);
    store.dispatch(request);
    await done;
    expect(visible(store), isFalse);
    expect((store.state.actionPlanState as ActionPlanSuccessState).plan.findAction('b')?.done, isTrue);
  });
}
