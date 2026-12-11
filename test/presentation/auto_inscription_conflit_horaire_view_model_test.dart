import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/presentation/auto_inscription_conflit_horaire_view_model.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';

import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  final conflit = AutoInscriptionConflitHoraire(
    sessionId: "id-session",
    evenement: EvenementEnConflit(
      titre: "Atelier CV",
      debut: DateTime(2026, 7, 17, 9),
      fin: DateTime(2026, 7, 17, 10, 30),
    ),
  );

  test('n’existe pas quand l’inscription n’a pas échoué', () {
    // Given
    final store = givenState().copyWith(autoInscriptionState: AutoInscriptionSuccessState()).store();

    // When
    final viewModel = AutoInscriptionConflitHoraireViewModel.create(store, "id-session");

    // Then
    expect(viewModel, isNull);
  });

  test('n’existe pas pour une autre session', () {
    // Given
    final store = givenState().copyWith(autoInscriptionState: AutoInscriptionFailureState(error: conflit)).store();

    // When
    final viewModel = AutoInscriptionConflitHoraireViewModel.create(store, "autre-session");

    // Then
    expect(viewModel, isNull);
  });

  test('indique le nom, la date et l’horaire de l’événement en conflit', () {
    // Given
    final store = givenState().copyWith(autoInscriptionState: AutoInscriptionFailureState(error: conflit)).store();

    // When
    final viewModel = AutoInscriptionConflitHoraireViewModel.create(store, "id-session");

    // Then
    expect(viewModel?.titre, "Tu ne peux pas t’inscrire à cet événement");
    expect(
      viewModel?.description,
      "Tu es déjà inscrit à « Atelier CV » le 17/07/2026 de 09:00 à 10:30. Tu peux annuler ton inscription pour t’inscrire ici.",
    );
  });

  test('garde un message générique quand l’événement en conflit est inconnu', () {
    // Given
    final store = givenState()
        .copyWith(
          autoInscriptionState: AutoInscriptionFailureState(
            error: AutoInscriptionConflitHoraire(sessionId: "id-session"),
          ),
        )
        .store();

    // When
    final viewModel = AutoInscriptionConflitHoraireViewModel.create(store, "id-session");

    // Then
    expect(
      viewModel?.description,
      "Tu as déjà un événement à cette heure-là. Tu peux annuler ton inscription pour t’inscrire ici.",
    );
  });

  test('ouvre mon agenda', () {
    // Given
    final store = StoreSpy.withState(
      givenState().copyWith(autoInscriptionState: AutoInscriptionFailureState(error: conflit)),
    );
    final viewModel = AutoInscriptionConflitHoraireViewModel.create(store, "id-session");

    // When
    viewModel!.onVoirAgenda();

    // Then
    expect(store.dispatchedAction, HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation));
  });
}
