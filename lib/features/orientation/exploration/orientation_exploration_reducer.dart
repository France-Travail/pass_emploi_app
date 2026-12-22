import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';

OrientationExplorationState orientationExplorationReducer(OrientationExplorationState current, dynamic action) {
  if (action is OrientationExplorationLoadingAction) return OrientationExplorationLoadingState();
  if (action is OrientationExplorationFailureAction) return OrientationExplorationFailureState();
  if (action is OrientationExplorationSuccessAction) return OrientationExplorationSuccessState(action.exploration);
  if (action is OrientationExplorationExitAction) return OrientationExplorationNotInitializedState();
  if (action is OrientationExplorationDecisionAction) return _decide(current, action);
  return current;
}

OrientationExplorationState _decide(OrientationExplorationState current, OrientationExplorationDecisionAction action) {
  if (current is! OrientationExplorationSuccessState) return current;
  if (current.propositionCourante?.id != action.idProposition) return current;
  return OrientationExplorationSuccessState(current.exploration, indexCourant: current.indexCourant + 1);
}
