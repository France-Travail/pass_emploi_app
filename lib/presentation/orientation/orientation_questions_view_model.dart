import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

class OrientationQuestionsViewModel extends Equatable {
  final DisplayState displayState;
  final OrientationQuestionnaire? questionnaire;
  final VoidCallback retry;

  const OrientationQuestionsViewModel({required this.displayState, required this.questionnaire, required this.retry});

  factory OrientationQuestionsViewModel.create(Store<AppState> store) {
    final state = store.state.orientationQuestionsState;
    return OrientationQuestionsViewModel(
      displayState: switch (state) {
        OrientationQuestionsSuccessState() => DisplayState.CONTENT,
        OrientationQuestionsFailureState() => DisplayState.FAILURE,
        OrientationQuestionsLoadingState() || OrientationQuestionsNotInitializedState() => DisplayState.LOADING,
      },
      questionnaire: state is OrientationQuestionsSuccessState ? state.questionnaire : null,
      retry: () => store.dispatch(OrientationQuestionsRequestAction()),
    );
  }

  @override
  List<Object?> get props => [displayState, questionnaire];
}
