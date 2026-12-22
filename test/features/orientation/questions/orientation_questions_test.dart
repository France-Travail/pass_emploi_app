import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';

import '../../../doubles/mocks.dart';
import '../../../doubles/orientation_questions_fixtures.dart';
import '../../../dsl/app_state_dsl.dart';
import '../../../dsl/matchers.dart';
import '../../../dsl/sut_redux.dart';

void main() {
  group('OrientationQuestions', () {
    final sut = StoreSut();

    group('when requesting', () {
      sut.whenDispatchingAction(() => OrientationQuestionsRequestAction());

      test('should load then succeed when request succeeds', () {
        final repository = MockOrientationQuestionsRepository();
        when(() => repository.get()).thenAnswer((_) async => mockOrientationQuestionnaire());

        sut.givenStore = givenState().loggedInUser().store((f) => {f.orientationQuestionsRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceed()]);
      });

      test('should load then fail when request fails', () {
        final repository = MockOrientationQuestionsRepository();
        when(() => repository.get()).thenAnswer((_) async => null);

        sut.givenStore = givenState().loggedInUser().store((f) => {f.orientationQuestionsRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFail()]);
      });

      test('should not reload questions already loaded', () async {
        final repository = MockOrientationQuestionsRepository();
        sut.givenStore = givenState()
            .loggedInUser()
            .copyWith(orientationQuestionsState: OrientationQuestionsSuccessState(mockOrientationQuestionnaire()))
            .store((f) => {f.orientationQuestionsRepository = repository});

        await sut.thenExpectNothing();

        verifyNever(() => repository.get());
      });

      test('should not request again while a request is running, so a late failure cannot erase a success', () async {
        final first = Completer<OrientationQuestionnaire?>();
        final second = Completer<OrientationQuestionnaire?>();
        final calls = [first, second];
        final repository = MockOrientationQuestionsRepository();
        when(() => repository.get()).thenAnswer((_) => calls.removeAt(0).future);
        final store = givenState().loggedInUser().store((f) => {f.orientationQuestionsRepository = repository});
        addTearDown(store.teardown);

        store.dispatch(OrientationQuestionsRequestAction());
        store.dispatch(OrientationQuestionsRequestAction());
        first.complete(mockOrientationQuestionnaire());
        await pumpEventQueue();
        second.complete(null);
        await pumpEventQueue();

        verify(() => repository.get()).called(1);
        expect(store.state.orientationQuestionsState, OrientationQuestionsSuccessState(mockOrientationQuestionnaire()));
      });

      test('should reload after a failure', () {
        final repository = MockOrientationQuestionsRepository();
        when(() => repository.get()).thenAnswer((_) async => mockOrientationQuestionnaire());

        sut.givenStore = givenState()
            .loggedInUser()
            .copyWith(orientationQuestionsState: OrientationQuestionsFailureState())
            .store((f) => {f.orientationQuestionsRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceed()]);
      });
    });
  });
}

Matcher _shouldLoad() => StateIs<OrientationQuestionsLoadingState>((state) => state.orientationQuestionsState);

Matcher _shouldFail() => StateIs<OrientationQuestionsFailureState>((state) => state.orientationQuestionsState);

Matcher _shouldSucceed() {
  return StateIs<OrientationQuestionsSuccessState>(
    (state) => state.orientationQuestionsState,
    (state) => expect(state.questionnaire, mockOrientationQuestionnaire()),
  );
}
