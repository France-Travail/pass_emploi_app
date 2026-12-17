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

    if (action is RequestLogoutAction || action is RepriseCompteInviteSuccessAction) {
      // Un compte invité supprimé ou rattaché ne doit pas transmettre son historique.
      if (owner != null &&
          store.state.configurationState.getBrand().isCej &&
          (owner.loginMode.isInvite() ||
              owner.loginMode.isDemo() ||
              (action is RequestLogoutAction && action.reason == LogoutReason.accountSuppression))) {
        await _repository.clearFirstCheck(owner.planHistoryKey);
      }
    } else if (action is ActionPlanRequestAction) {
      // For a jeune accompagné, the plan is synced with the server by the onboarding questionnaire middleware.
      if (_persistedPlanUserId(store) != null) return;
      await _loadStoredPlan(store);
    } else if (action is ActionPlanGenerateAction) {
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
      );
      if (plan == null) {
        store.dispatch(ActionPlanFailureAction());
      } else {
        await store.publishActionPlan(_repository, owner, plan);
      }
    } else if (action is ActionPlanToggleDoneAction) {
      final before = _currentPlan(store);
      final userId = _persistedPlanUserId(store);
      if (userId != null) {
        final current = before?.findAction(action.actionId);
        if (current == null) return;
        final sent = await _repository.sendDone(userId, action.actionId, done: !current.done);
        if (!sent) {
          store.dispatch(ActionPlanFailureAction());
          return;
        }
      }
      final plan = await _repository.toggleDone(action.actionId);
      if (plan != null) {
        await store.publishActionPlan(_repository, owner, plan);
        if (store.hasPlanOwnerChanged(owner)) return;
        _track(before, plan, action.actionId, deleted: false);
      }
    } else if (action is ActionPlanDeleteAction) {
      final before = _currentPlan(store);
      final userId = _persistedPlanUserId(store);
      if (userId != null) {
        if (before?.findAction(action.actionId) == null) return;
        final sent = await _repository.sendDelete(userId, action.actionId);
        if (!sent) {
          store.dispatch(ActionPlanFailureAction());
          return;
        }
      }
      final plan = await _repository.deleteAction(action.actionId);
      if (plan != null) {
        await store.publishActionPlan(_repository, owner, plan);
        if (store.hasPlanOwnerChanged(owner)) return;
        _track(before, plan, action.actionId, deleted: true);
      }
    } else if (action is ActionPlanDeclareAction) {
      final declaration = store.state.actionPlanDeclarationState;
      if (declaration is ActionPlanDeclarationLoadingState && declaration.actionId == action.actionId) return;
      final before = _currentPlan(store);
      final userId = _persistedPlanUserId(store);
      if (userId == null || before?.findAction(action.actionId) == null) {
        store.dispatch(ActionPlanDeclarationFailureAction(action.actionId, ActionPlanDeclarationFailureReason.autre));
        return;
      }
      store.dispatch(ActionPlanDeclarationLoadingAction(action.actionId));
      final result = await _repository.sendDeclaration(
        userId,
        action.actionId,
        date: action.date,
        commentaire: action.commentaire,
      );
      switch (result) {
        case ActionPlanDeclarationFailure(:final reason):
          store.dispatch(ActionPlanDeclarationFailureAction(action.actionId, reason));
        case ActionPlanDeclarationSuccess():
          if (_currentPlan(store)?.findAction(action.actionId)?.done != true) {
            final plan = await _repository.toggleDone(action.actionId);
            if (plan != null) {
              await store.publishActionPlan(_repository, owner, plan);
              if (store.hasPlanOwnerChanged(owner)) return;
              _track(before, plan, action.actionId, deleted: false);
            }
          }
          store.dispatch(ActionPlanDeclarationSuccessAction(action.actionId));
      }
    } else if (action is ActionPlanFeedbackAction) {
      final plan = await _repository.giveFeedback(action.objectiveId);
      if (plan != null) await store.publishActionPlan(_repository, owner, plan);
    }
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
