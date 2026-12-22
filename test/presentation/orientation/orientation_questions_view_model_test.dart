import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_questions_view_model.dart';

import '../../doubles/orientation_questions_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  for (final (state, displayState) in [
    (OrientationQuestionsNotInitializedState(), DisplayState.LOADING),
    (OrientationQuestionsLoadingState(), DisplayState.LOADING),
    (OrientationQuestionsFailureState(), DisplayState.FAILURE),
  ]) {
    test('${state.runtimeType} : $displayState, sans question', () {
      final store = givenState().copyWith(orientationQuestionsState: state).store();

      final viewModel = OrientationQuestionsViewModel.create(store);

      expect(viewModel.displayState, displayState);
      expect(viewModel.questionnaire, isNull);
    });
  }

  test('succès : affiche les questions', () {
    final store = givenState()
        .copyWith(orientationQuestionsState: OrientationQuestionsSuccessState(mockOrientationQuestionnaire()))
        .store();

    final viewModel = OrientationQuestionsViewModel.create(store);

    expect(viewModel.displayState, DisplayState.CONTENT);
    expect(viewModel.questionnaire, mockOrientationQuestionnaire());
  });

  test('réessayer redemande les questions', () {
    final store = StoreSpy();

    OrientationQuestionsViewModel.create(store).retry();

    expect(store.dispatchedAction, isA<OrientationQuestionsRequestAction>());
  });
}
