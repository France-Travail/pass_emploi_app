import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/orientation_questions_repository.dart';
import 'package:redux/redux.dart';

class OrientationQuestionsMiddleware extends MiddlewareClass<AppState> {
  final OrientationQuestionsRepository _repository;

  OrientationQuestionsMiddleware(this._repository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    next(action);
    if (action is! OrientationQuestionsRequestAction) return;
    final current = store.state.orientationQuestionsState;
    if (current is OrientationQuestionsSuccessState || current is OrientationQuestionsLoadingState) return;

    store.dispatch(OrientationQuestionsLoadingAction());
    final questionnaire = await _repository.get();
    if (questionnaire != null) {
      store.dispatch(OrientationQuestionsSuccessAction(questionnaire));
    } else {
      store.dispatch(OrientationQuestionsFailureAction());
    }
  }
}
