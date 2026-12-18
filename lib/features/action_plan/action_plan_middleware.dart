import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_tracking.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:redux/redux.dart';

class ActionPlanMiddleware extends MiddlewareClass<AppState> {
  final ActionPlanRepository _repository;

  ActionPlanMiddleware(this._repository);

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
        await _generate(store, owner, action);
      case ActionPlanToggleDoneAction(:final actionId):
        await _toggleDone(store, owner, actionId);
      case ActionPlanDeleteAction(:final actionId):
        await _delete(store, owner, actionId);
      case ActionPlanDeclareAction():
        await _declare(store, owner, action);
      case ActionPlanFeedbackAction(:final objectiveId):
        await _giveFeedback(store, owner, objectiveId);
    }
  }

  Future<void> _onSessionEnd(AppState state, User? owner, {LogoutReason? reason}) async {
    if (owner == null || !state.configurationState.getBrand().isCej) return;
    final temporaryProfile = owner.loginMode.isInvite() || owner.loginMode.isDemo();
    if (temporaryProfile || reason == LogoutReason.accountSuppression) {
      await _repository.clearFirstCheck(owner.planHistoryKey);
    }
  }

  Future<void> _generate(Store<AppState> store, User? owner, ActionPlanGenerateAction action) async {
    final userId = store.state.userId();
    if (userId == null) {
      store.dispatch(ActionPlanFailureAction());
      return;
    }
    store.dispatch(ActionPlanLoadingAction());
    final plan = await _repository.generate(userId, action.answers, keepLocalProgress: store.state.isInviteLoginMode());
    if (plan == null) {
      store.dispatch(ActionPlanFailureAction());
      return;
    }
    await store.publishActionPlan(_repository, owner, plan);
  }

  Future<void> _toggleDone(Store<AppState> store, User? owner, String actionId) async {
    final before = _currentPlan(store);
    final userId = _persistedPlanUserId(store);
    if (userId != null) {
      final current = before?.findAction(actionId);
      if (current == null) return;
      if (!await _repository.sendDone(userId, actionId, done: !current.done)) {
        store.dispatch(ActionPlanFailureAction());
        return;
      }
    }
    final plan = await _repository.toggleDone(actionId);
    await _publishChange(store, owner, before, plan, actionId, deleted: false);
  }

  Future<void> _delete(Store<AppState> store, User? owner, String actionId) async {
    final before = _currentPlan(store);
    final userId = _persistedPlanUserId(store);
    if (userId != null) {
      if (before?.findAction(actionId) == null) return;
      if (!await _repository.sendDelete(userId, actionId)) {
        store.dispatch(ActionPlanFailureAction());
        return;
      }
    }
    final plan = await _repository.deleteAction(actionId);
    await _publishChange(store, owner, before, plan, actionId, deleted: true);
  }

  Future<void> _declare(Store<AppState> store, User? owner, ActionPlanDeclareAction action) async {
    final actionId = action.actionId;
    final declaration = store.state.actionPlanDeclarationState;
    if (declaration is ActionPlanDeclarationLoadingState && declaration.actionId == actionId) return;

    final before = _currentPlan(store);
    final userId = _persistedPlanUserId(store);
    if (userId == null || before?.findAction(actionId) == null) {
      store.dispatch(ActionPlanDeclarationFailureAction(actionId, ActionPlanDeclarationFailureReason.autre));
      return;
    }

    store.dispatch(ActionPlanDeclarationLoadingAction(actionId));
    final result = await _repository.sendDeclaration(
      userId,
      actionId,
      date: action.date,
      commentaire: action.commentaire,
    );
    if (result case ActionPlanDeclarationFailure(:final reason)) {
      store.dispatch(ActionPlanDeclarationFailureAction(actionId, reason));
      return;
    }

    if (_currentPlan(store)?.findAction(actionId)?.done != true) {
      final plan = await _repository.toggleDone(actionId);
      await _publishChange(store, owner, before, plan, actionId, deleted: false);
      if (store.hasPlanOwnerChanged(owner)) return;
    }
    store.dispatch(ActionPlanDeclarationSuccessAction(actionId));
  }

  Future<void> _giveFeedback(Store<AppState> store, User? owner, String objectiveId) async {
    final plan = await _repository.giveFeedback(objectiveId);
    if (plan != null) await store.publishActionPlan(_repository, owner, plan);
  }

  Future<void> _publishChange(
    Store<AppState> store,
    User? owner,
    ActionPlan? before,
    ActionPlan? after,
    String actionId, {
    required bool deleted,
  }) async {
    if (after == null) return;
    await store.publishActionPlan(_repository, owner, after);
    if (store.hasPlanOwnerChanged(owner)) return;
    _track(before, after, actionId, deleted: deleted);
  }

  Future<void> _loadStoredPlan(Store<AppState> store) async {
    final owner = store.state.user();
    store.dispatch(ActionPlanLoadingAction());
    final plan = await _repository.getStoredPlan();
    if (plan == null) {
      store.dispatch(ActionPlanEmptyAction());
    } else {
      await store.publishActionPlan(_repository, owner, plan);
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

extension ActionPlanProfile on User {
  String get planHistoryKey => '${loginMode.name}_$id';
}

extension PublishActionPlan on Store<AppState> {
  bool hasPlanOwnerChanged(User? owner) => state.configurationState.getBrand().isCej && state.user() != owner;

  // Seul le plan confirmé (généré, restauré ou modifié) fait foi, jamais l'intention de cocher.
  Future<void> publishActionPlan(
    ActionPlanRepository repository,
    User? owner,
    ActionPlan plan,
  ) async {
    if (hasPlanOwnerChanged(owner)) return;
    if (!state.configurationState.getBrand().isCej || owner == null || plan.objectives.isEmpty) {
      dispatch(ActionPlanSuccessAction(plan));
      return;
    }
    final showHelp = await repository.shouldShowHelp(
      owner.planHistoryKey,
      checked: plan.doneActionIds.isNotEmpty,
    );
    if (!hasPlanOwnerChanged(owner)) dispatch(ActionPlanSuccessAction(plan, showHelp: showHelp));
  }
}
