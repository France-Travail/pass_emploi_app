import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/fonctionnalites/fonctionnalites_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';

ActionPlanState actionPlanReducer(ActionPlanState current, dynamic action) {
  if (action is LoginSuccessAction) return ActionPlanNotInitializedState();
  if (action is ActionPlanRefreshDeferredAction) return ActionPlanRefreshDeferredState(fonctionnalitesResolved: false);
  if (action is FonctionnalitesSuccessAction && current is ActionPlanRefreshDeferredState) {
    return ActionPlanRefreshDeferredState(fonctionnalitesResolved: true);
  }
  if (action is ActionPlanLoadingAction) return ActionPlanLoadingState();
  if (action is ActionPlanSuccessAction) return ActionPlanSuccessState(action.plan, showHelp: action.showHelp);
  if (action is ActionPlanEmptyAction) return ActionPlanEmptyState();
  if (action is ActionPlanFailureAction) return ActionPlanFailureState();
  return current;
}
