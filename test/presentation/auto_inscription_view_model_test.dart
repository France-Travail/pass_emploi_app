import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_state.dart';
import 'package:pass_emploi_app/presentation/auto_inscription_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';

import '../dsl/app_state_dsl.dart';

void main() {
  group('should display state', () {
    void assertDisplayState(AutoInscriptionState state, DisplayState expected) {
      test('when $expected', () {
        // Given
        final store = givenState().copyWith(autoInscriptionState: state).store();

        // When
        final viewModel = AutoInscriptionViewModel.create(store, "id-session");

        // Then
        expect(viewModel.displayState, expected);
      });
    }

    assertDisplayState(AutoInscriptionNotInitializedState(), DisplayState.LOADING);
    assertDisplayState(AutoInscriptionLoadingState(), DisplayState.LOADING);
    assertDisplayState(AutoInscriptionFailureState(error: AutoInscriptionGenericError()), DisplayState.FAILURE);
    assertDisplayState(AutoInscriptionSuccessState(), DisplayState.CONTENT);
  });

  group('error message', () {
    void assertErrorMessage(AutoInscriptionState state, String? expected) {
      test('when $expected', () {
        // Given
        final store = givenState().copyWith(autoInscriptionState: state).store();

        // When
        final viewModel = AutoInscriptionViewModel.create(store, "id-session");

        // Then
        expect(viewModel.errorMessage, expected);
      });
    }

    assertErrorMessage(
      AutoInscriptionFailureState(error: AutoInscriptionGenericError()),
      null,
    );
    assertErrorMessage(
      AutoInscriptionFailureState(error: AutoInscriptionNombrePlacesInsuffisantes()),
      "Cet événement est victime de son succès. Il n'y a plus de place disponible.",
    );
    assertErrorMessage(
      AutoInscriptionFailureState(error: AutoInscriptionConseillerInactif()),
      "Ton conseiller est inactif",
    );
    assertErrorMessage(
      AutoInscriptionFailureState(error: AutoInscriptionConflitHoraire(sessionId: "id-session")),
      null,
    );
    assertErrorMessage(
      AutoInscriptionSuccessState(),
      null,
    );
  });

  group('conflit horaire', () {
    test('est vrai quand l’inscription échoue pour conflit horaire', () {
      // Given
      final store = givenState()
          .copyWith(
            autoInscriptionState: AutoInscriptionFailureState(
              error: AutoInscriptionConflitHoraire(sessionId: "id-session"),
            ),
          )
          .store();

      // When
      final viewModel = AutoInscriptionViewModel.create(store, "id-session");

      // Then
      expect(viewModel.estConflitHoraire, isTrue);
      expect(viewModel.displayState, DisplayState.LOADING);
      expect(AutoInscriptionViewModel.create(store, "autre-session").estConflitHoraire, isFalse);
    });

    test('est faux pour une autre erreur', () {
      // Given
      final store = givenState()
          .copyWith(autoInscriptionState: AutoInscriptionFailureState(error: AutoInscriptionGenericError()))
          .store();

      // When
      final viewModel = AutoInscriptionViewModel.create(store, "id-session");

      // Then
      expect(viewModel.estConflitHoraire, isFalse);
    });
  });
}
