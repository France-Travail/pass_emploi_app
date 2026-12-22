import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';

OrientationQuestionsState orientationQuestionsReducer(OrientationQuestionsState current, dynamic action) {
  if (action is OrientationQuestionsLoadingAction) return OrientationQuestionsLoadingState();
  if (action is OrientationQuestionsFailureAction) return OrientationQuestionsFailureState();
  if (action is OrientationQuestionsSuccessAction) return OrientationQuestionsSuccessState(action.questionnaire);
  return current;
}
