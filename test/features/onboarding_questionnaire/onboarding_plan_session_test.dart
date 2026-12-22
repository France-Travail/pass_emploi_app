import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_middleware.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_middleware.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:pass_emploi_app/repositories/onboarding_questionnaire_repository.dart';
import 'package:redux/redux.dart';

import '../../doubles/dio_mock.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  const answers = OnboardingQuestionnaireAnswers(
    situation: QuestionnaireSituation.lycee,
    objectifs: {QuestionnaireObjectif.alternance},
  );
  late DioMock client;
  late FlutterSecureStorageSpy storage;
  late ActionPlanRepository plans;
  late OnboardingQuestionnaireRepository questionnaire;
  late Store<AppState> store;
  late String planUrl;
  late String questionnaireUrl;

  setUp(() {
    storage = FlutterSecureStorageSpy(delay: Duration.zero);
    client = DioMock();
    plans = ActionPlanRepository(client, storage);
    questionnaire = OnboardingQuestionnaireRepository(storage);
    final help = ActionPlanHelpRepository(storage, plans);
    store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser(),
      middleware: [
        OnboardingQuestionnaireMiddleware(questionnaire, plans, help).call,
        ActionPlanMiddleware(plans, help).call,
      ],
    );
    planUrl = '/jeunes/${store.state.userId()}/plan-action';
    questionnaireUrl = '/jeunes/${store.state.userId()}/questionnaire';
  });

  Response<dynamic> response(Map<String, dynamic> data) => Response<dynamic>(
    requestOptions: RequestOptions(path: planUrl),
    data: data,
    statusCode: 200,
  );

  Map<String, dynamic> plan(String id, {bool checked = false}) => {
    'id': id,
    'objectives': [
      {
        'id': 'objectif',
        'titre': 'Emploi',
        'theme': 'EMPLOI',
        'actions': [
          {'id': 'cv', 'libelle': 'CV', 'type': 'CONSEIL', 'terminee': checked},
        ],
      },
    ],
  };

  Future<void> switchAccount({required bool finished}) async {
    final otherUser = store.state.user()!.copyWith(id: 'B');
    store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
    await Future<void>.delayed(Duration.zero);
    store.dispatch(LoginSuccessAction(otherUser));
    final otherPlan = ActionPlan.fromApiJson(plan('planB'));
    await plans.savePlan(otherPlan);
    await questionnaire.saveAnswers(answers);
    await questionnaire.setFinished(finished);
    store.dispatch(ActionPlanSuccessAction(otherPlan, showHelp: true));
  }

  Future<void> expectNoEffect(Completer<Response<dynamic>> pending, int status) async {
    final before = Map.of(await storage.readAll());
    final state = store.state;
    if (status == 200) {
      pending.complete(response(plan('planA', checked: true)));
    } else if (status == 204) {
      pending.complete(
        Response<dynamic>(
          requestOptions: RequestOptions(path: planUrl),
          statusCode: status,
          data: '',
        ),
      );
    } else {
      final options = RequestOptions(path: planUrl);
      pending.completeError(
        DioException.badResponse(
          statusCode: status,
          requestOptions: options,
          response: Response<dynamic>(requestOptions: options, statusCode: status),
        ),
      );
    }
    await Future<void>.delayed(Duration.zero);
    expect(await storage.readAll(), before);
    expect(store.state.actionPlanState, same(state.actionPlanState));
    expect(store.state.onboardingQuestionnaireState, same(state.onboardingQuestionnaireState));
  }

  test('la déconnexion efface aussi les modifications locales déjà en cours', () async {
    await plans.savePlan(ActionPlan.fromApiJson(plan('planA')));
    final pending = plans.toggleDone('cv');
    await plans.clear();
    await pending;
    expect(await storage.readAll(), isEmpty);
  });

  for (final status in [200, 204, 404, 500]) {
    test(
      'une synchronisation tardive ($status) laisse le plan et le questionnaire du nouveau compte intacts',
      () async {
        final pending = Completer<Response<dynamic>>();
        when(() => client.get<dynamic>(planUrl)).thenAnswer((_) => pending.future);
        store.dispatch(OnboardingQuestionnaireRequestAction());
        await untilCalled(() => client.get<dynamic>(planUrl));
        await switchAccount(finished: true);
        await expectNoEffect(pending, status);
      },
    );
  }

  for (final action in [OnboardingQuestionnaireCompleteAction(answers), ActionPlanGenerateAction(answers)]) {
    for (final status in [200, 500]) {
      test(
        'une génération tardive ($status) est ignorée après changement de compte via ${action.runtimeType}',
        () async {
          final pending = Completer<Response<dynamic>>();
          when(() => client.post<dynamic>(planUrl, data: any(named: 'data'))).thenAnswer((_) => pending.future);
          store.dispatch(action);
          await untilCalled(() => client.post<dynamic>(planUrl, data: any(named: 'data')));
          await switchAccount(finished: false);
          await expectNoEffect(pending, status);
        },
      );
    }
  }

  test('la restauration tardive des réponses ne modifie pas le questionnaire du nouveau compte', () async {
    final pending = Completer<Response<dynamic>>();
    when(() => client.get<dynamic>(planUrl)).thenAnswer((_) async => response(plan('planA')));
    when(() => client.get<dynamic>(questionnaireUrl)).thenAnswer((_) => pending.future);
    store.dispatch(OnboardingQuestionnaireRequestAction());
    await untilCalled(() => client.get<dynamic>(questionnaireUrl));
    await switchAccount(finished: false);
    final before = store.state.onboardingQuestionnaireState;
    pending.complete(response({'situation': 'COLLEGE'}));
    await Future<void>.delayed(Duration.zero);
    expect(await questionnaire.getAnswers(), answers);
    expect(store.state.onboardingQuestionnaireState, same(before));
  });

  for (final action in [OnboardingQuestionnaireRequestAction(), OnboardingQuestionnaireCompleteAction(answers)]) {
    test('${action.runtimeType} affiche l’aide jusqu’à la première coche et conserve son historique', () async {
      await questionnaire.saveAnswers(answers);
      for (final (checked, visible) in [(false, true), (true, false), (false, false)]) {
        final result = response(plan('planA', checked: checked));
        when(() => client.get<dynamic>(planUrl)).thenAnswer((_) async => result);
        when(() => client.post<dynamic>(planUrl, data: any(named: 'data'))).thenAnswer((_) async => result);
        store.dispatch(action);
        await Future<void>.delayed(Duration.zero);
        final current = store.state.actionPlanState as ActionPlanSuccessState;
        expect(current.plan.doneActionIds.isNotEmpty, checked);
        expect(current.showHelp, visible);
      }
    });
  }
}
