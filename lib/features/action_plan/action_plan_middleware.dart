import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_publisher.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_tracking.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:redux/redux.dart';

class ActionPlanMiddleware extends MiddlewareClass<AppState> {
  final ActionPlanRepository _repository;
  final ActionPlanHelpRepository _helpRepository;

  ActionPlanMiddleware(this._repository, this._helpRepository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final owner = store.state.user();
    next(action);

    switch (action) {
      case RequestLogoutAction(:final reason):
        await _onSessionEnd(store.state, owner, reason: reason);
      case RepriseCompteInviteSuccessAction():
        await _onSessionEnd(store.state, owner);
      case ActionPlanRequestAction():
        if (_persistedPlanUserId(store) == null) await _loadStoredPlan(store);
      case ActionPlanGenerateAction():
        await _generate(store, action);
      case ActionPlanToggleDoneAction(:final actionId):
        await _toggleDone(store, actionId);
      case ActionPlanDeleteAction(:final actionId):
        await _delete(store, actionId);
      case ActionPlanDeclareAction():
        await _declare(store, action);
      case ActionPlanFeedbackAction(:final objectiveId):
        await _giveFeedback(store, objectiveId);
    }
  }

  Future<void> _onSessionEnd(AppState state, User? owner, {LogoutReason? reason}) async {
    if (owner == null || !state.configurationState.getBrand().isCej) return;
    final temporaryProfile = owner.loginMode.isInvite() || owner.loginMode.isDemo();
    if (temporaryProfile || reason == LogoutReason.accountSuppression) {
      await _helpRepository.clearFirstCheck(owner);
    }
  }

  Future<void> _generate(Store<AppState> store, ActionPlanGenerateAction action) async {
    final publisher = ActionPlanPublisher(store, _helpRepository);
    final userId = store.state.userId();
    if (userId == null) {
      store.dispatch(ActionPlanFailureAction());
      return;
    }
    store.dispatch(ActionPlanLoadingAction());
    final plan = await _repository.generate(
      userId,
      action.answers,
      keepLocalProgress: store.state.isInviteLoginMode(),
      isCurrent: () => publisher.isCurrent,
    );
    if (!publisher.isCurrent) return;
    if (plan == null) {
      store.dispatch(ActionPlanFailureAction());
      return;
    }
    await publisher.publish(plan);
  }

  Future<void> _toggleDone(Store<AppState> store, String actionId) async {
    final publisher = ActionPlanPublisher(store, _helpRepository);
    final before = _currentPlan(store);
    final userId = _persistedPlanUserId(store);
    if (userId != null) {
      final current = before?.findAction(actionId);
      if (current == null) return;
      final sent = await _repository.sendDone(
        userId,
        actionId,
        done: !current.done,
        isCurrent: () => publisher.isCurrent,
      );
      if (!publisher.isCurrent) return;
      if (!sent) {
        store.dispatch(ActionPlanFailureAction());
        return;
      }
    }
    final plan = await _repository.toggleDone(actionId);
    await _publishChange(publisher, before, plan, actionId, deleted: false);
  }

  Future<void> _delete(Store<AppState> store, String actionId) async {
    final publisher = ActionPlanPublisher(store, _helpRepository);
    final before = _currentPlan(store);
    final userId = _persistedPlanUserId(store);
    if (userId != null) {
      if (before?.findAction(actionId) == null) return;
      final sent = await _repository.sendDelete(userId, actionId);
      if (!publisher.isCurrent) return;
      if (!sent) {
        store.dispatch(ActionPlanFailureAction());
        return;
      }
    }
    final plan = await _repository.deleteAction(actionId);
    await _publishChange(publisher, before, plan, actionId, deleted: true);
  }

  Future<void> _declare(Store<AppState> store, ActionPlanDeclareAction action) async {
    final publisher = ActionPlanPublisher(store, _helpRepository);
    final actionId = action.actionId;
    final declaration = store.state.actionPlanDeclarationState;
    if (declaration is ActionPlanDeclarationLoadingState && declaration.actionId == actionId) return;

    final before = _currentPlan(store);
    final userId = _persistedPlanUserId(store);
    if (store.state.accompagnement() == Accompagnement.ftEspaceCandidat) return;
    if (userId == null || before?.findAction(actionId) == null) {
      store.dispatch(ActionPlanDeclarationFailureAction(actionId, ActionPlanDeclarationFailureReason.autre));
      return;
    }

    store.dispatch(ActionPlanDeclarationLoadingAction(actionId));
    final result = await _repository.sendDeclaration(
      userId,
      actionId,
      isCurrent: () => publisher.isCurrent,
      date: action.date,
      commentaire: action.commentaire,
    );
    if (!publisher.isCurrent) return;
    if (result case ActionPlanDeclarationFailure(:final reason)) {
      store.dispatch(ActionPlanDeclarationFailureAction(actionId, reason));
      return;
    }

    if (_currentPlan(store)?.findAction(actionId)?.done != true) {
      final plan = await _repository.toggleDone(actionId);
      await _publishChange(publisher, before, plan, actionId, deleted: false);
      if (!publisher.isCurrent) return;
    }
    store.dispatch(ActionPlanDeclarationSuccessAction(actionId));
  }

  Future<void> _giveFeedback(Store<AppState> store, String objectiveId) async {
    final publisher = ActionPlanPublisher(store, _helpRepository);
    final plan = await _repository.giveFeedback(objectiveId);
    if (plan != null) await publisher.publish(plan);
  }

  Future<void> _publishChange(
    ActionPlanPublisher publisher,
    ActionPlan? before,
    ActionPlan? after,
    String actionId, {
    required bool deleted,
  }) async {
    if (after == null) return;
    await publisher.publish(after);
    if (!publisher.isCurrent) return;
    _track(before, after, actionId, deleted: deleted);
  }

  Future<void> _loadStoredPlan(Store<AppState> store) async {
    final publisher = ActionPlanPublisher(store, _helpRepository);
    store.dispatch(ActionPlanLoadingAction());
    final plan = await _repository.getStoredPlan();
    if (!publisher.isCurrent) return;
    if (plan == null) {
      store.dispatch(ActionPlanEmptyAction());
    } else {
      await publisher.publish(plan);
    }
  }

  String? _persistedPlanUserId(Store<AppState> store) {
    if (store.state.isInviteLoginMode()) return null;
    return store.state.userId();
  }

  ActionPlan? _currentPlan(Store<AppState> store) {
    final state = store.state.actionPlanState;
    return state is ActionPlanSuccessState ? state.plan : null;
  }

  void _track(ActionPlan? before, ActionPlan after, String actionId, {required bool deleted}) {
    for (final event in actionPlanChangeEvents(before: before, after: after, actionId: actionId, deleted: deleted)) {
      event.send();
    }
  }
}
