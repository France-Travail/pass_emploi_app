import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_middleware.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_middleware.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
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
  late ActionPlanHelpRepository help;
  setUp(() {
    preferences = FlutterSecureStorageSpy(delay: Duration.zero);
    client = DioMock();
    repository = ActionPlanRepository(client, preferences);
    help = ActionPlanHelpRepository(preferences, repository);
  });

  Store<AppState> session(AppState state) => Store<AppState>(
    reducer,
    initialState: state,
    middleware: [ActionPlanMiddleware(repository, help).call],
  );

  bool visible(Store<AppState> store) => (store.state.actionPlanState as ActionPlanSuccessState).showHelp;

  Future<void> loadGuestPlan(Store<AppState> store) async {
    final ready = store.onChange.firstWhere((s) => s.actionPlanState is ActionPlanSuccessState);
    store.dispatch(ActionPlanRequestAction());
    await ready;
  }

  group('historique de la première coche en fin de session', () {
    final demo = givenState().loggedInUser(loginMode: LoginMode.DEMO_MILO);
    for (final (label, profile, action, reset) in [
      ('rattachement invité', guest, RepriseCompteInviteSuccessAction(), true),
      ('déconnexion invité', guest, RequestLogoutAction(LogoutReason.userLogout), true),
      ('suppression invité', guest, RequestLogoutAction(LogoutReason.accountSuppression), true),
      ('déconnexion démo', demo, RequestLogoutAction(LogoutReason.userLogout), true),
      ('suppression du compte accompagné', connected, RequestLogoutAction(LogoutReason.accountSuppression), true),
      ('déconnexion du compte accompagné', connected, RequestLogoutAction(LogoutReason.userLogout), false),
      ('session expirée du compte accompagné', connected, RequestLogoutAction(LogoutReason.apiResponse401), false),
    ]) {
      test(label, () async {
        when(
          () => client.patch<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) async => DioFakeResponse());
        await repository.savePlan(plan);
        final store = session(profile.withActionPlanSuccess(plan));
        for (final checked in [true, false]) {
          final updated = store.onChange.firstWhere((state) {
            final current = state.actionPlanState as ActionPlanSuccessState;
            return current.plan.findAction('a')?.done == checked;
          });
          store.dispatch(ActionPlanToggleDoneAction('a'));
          await updated;
          expect(visible(store), isFalse);
        }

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

  Future<Store<AppState>> loginGuest({bool restored = true}) async {
    final store = Store<AppState>(
      reducer,
      initialState: givenState(),
      middleware: [
        OnboardingQuestionnaireMiddleware(MockOnboardingQuestionnaireRepository(), repository, help).call,
        ActionPlanMiddleware(repository, help).call,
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
    await loadGuestPlan(store);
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
    await loadGuestPlan(store);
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
      await repository.savePlan(plan);
      await loadGuestPlan(store);
      expect(visible(store), isTrue);
    }
  });

  test('une déconnexion pendant la publication du plan ne valide pas la déclaration dans le compte suivant', () async {
    final delayed = MockActionPlanHelpRepository();
    final plans = MockActionPlanRepository();
    final pending = Completer<bool>();
    when(() => plans.toggleDone('b')).thenAnswer((_) async => plan.toggleDone('b'));
    when(() => delayed.shouldShowHelp(any(), checked: true)).thenAnswer((_) => pending.future);
    final store = Store<AppState>(
      reducer,
      initialState: connected.withActionPlanSuccess(plan),
      middleware: [ActionPlanMiddleware(plans, delayed).call],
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

  test('suppression et avis sur un objectif ne comptent pas comme une coche', () async {
    final store = session(guest);
    await repository.savePlan(plan);
    await loadGuestPlan(store);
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
    final store = session(connected.copyWith(actionPlanState: ActionPlanSuccessState(plan, showHelp: true)));
    await repository.savePlan(plan);
    store.dispatch(ActionPlanDeclarationResetAction());
    expect(visible(store), isTrue);
    final request = ActionPlanDeclareAction('b', DateTime(2026, 12, 17), null);
    when(
      () => client.patch<dynamic>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenThrow(Exception());
    final rejected = store.onChange.firstWhere(
      (s) => s.actionPlanDeclarationState is ActionPlanDeclarationFailureState,
    );
    store.dispatch(request);
    await rejected;
    expect(visible(store), isTrue);

    when(
      () => client.patch<dynamic>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((_) async => DioFakeResponse());
    final done = store.onChange.firstWhere((s) => s.actionPlanDeclarationState is ActionPlanDeclarationSuccessState);
    store.dispatch(request);
    await done;
    expect(visible(store), isFalse);
    expect((store.state.actionPlanState as ActionPlanSuccessState).plan.findAction('b')?.done, isTrue);
  });
}
