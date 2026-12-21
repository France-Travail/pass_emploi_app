import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_publisher.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

import '../../doubles/mocks.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  const empty = ActionPlan(id: 'vide', greeting: '', objectives: []);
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
        ],
      ),
    ],
  );
  final connected = givenState().loggedInMiloUser();
  final owner = connected.user()!;
  final next = owner.copyWith(id: 'autre');
  late MockActionPlanHelpRepository help;

  setUp(() {
    help = MockActionPlanHelpRepository();
  });

  test('pass emploi publie le plan sans consulter ni modifier l’historique', () async {
    final store = Store<AppState>(reducer, initialState: givenPassEmploiState().loggedInMiloUser());
    final publisher = ActionPlanPublisher(store, help);
    for (final value in [plan, plan.toggleDone('a')]) {
      await publisher.publish(value);
      expect(store.state.actionPlanState, ActionPlanSuccessState(value));
    }
    verifyZeroInteractions(help);
  });

  test('un plan vide ou sans profil actif ne consulte pas l’historique', () async {
    final store = Store<AppState>(reducer, initialState: givenState());
    await ActionPlanPublisher(store, help).publish(plan);
    expect(store.state.actionPlanState, ActionPlanSuccessState(plan));
    store.dispatch(LoginSuccessAction(owner));
    await ActionPlanPublisher(store, help).publish(empty);
    expect(store.state.actionPlanState, ActionPlanSuccessState(empty));
    verifyZeroInteractions(help);
  });

  test('un plan tardif, même vide, ne remplace pas celui du nouveau compte', () async {
    final store = Store<AppState>(reducer, initialState: givenState());
    final anonymous = ActionPlanPublisher(store, help);
    store.dispatch(LoginSuccessAction(owner));
    final previous = ActionPlanPublisher(store, help);
    store.dispatch(LoginSuccessAction(next));
    await ActionPlanPublisher(store, help).publish(plan);
    final current = store.state.actionPlanState;
    await anonymous.publish(empty);
    await previous.publish(empty);
    await previous.publish(plan.toggleDone('a'));
    expect(store.state.actionPlanState, same(current));
    verifyNever(() => help.shouldShowHelp(owner, checked: any(named: 'checked')));
  });

  test('une nouvelle connexion du même profil invalide aussi les opérations précédentes', () async {
    final store = Store<AppState>(reducer, initialState: connected);
    final previous = ActionPlanPublisher(store, help);
    store.dispatch(LoginSuccessAction(owner));
    await previous.publish(plan);
    expect(store.state.actionPlanState, isA<ActionPlanNotInitializedState>());
    verifyZeroInteractions(help);
  });

  test('un changement de compte pendant la lecture du témoin écarte la réponse tardive', () async {
    final store = Store<AppState>(reducer, initialState: connected);
    final pending = Completer<bool>();
    when(() => help.shouldShowHelp(owner, checked: false)).thenAnswer((_) => pending.future);
    final publication = ActionPlanPublisher(store, help).publish(plan);
    store.dispatch(LoginSuccessAction(next));
    await ActionPlanPublisher(store, help).publish(plan.toggleDone('a'));
    final current = store.state.actionPlanState;
    pending.complete(true);
    await publication;
    expect(store.state.actionPlanState, same(current));
  });
}
