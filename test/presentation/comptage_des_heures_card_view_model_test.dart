import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_actions.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/presentation/comptage_des_heures_card_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';

import '../doubles/fixtures.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  group('display state', () {
    test('dshould be loading when comptage des heures is not initialized', () {
      // Given
      final store = givenState().loggedInMiloUser().withComptageDesHeuresNotInitialized().store();

      // When
      final viewModel = ComptageDesHeuresCardViewModel.create(store);

      // Then
      expect(viewModel.displayState, DisplayState.LOADING);
    });

    test('should be failure when comptage des heures is failure', () {
      // Given
      final store = givenState().loggedInMiloUser().withComptageDesHeuresFailure().store();

      // When
      final viewModel = ComptageDesHeuresCardViewModel.create(store);

      // Then
      expect(viewModel.displayState, DisplayState.FAILURE);
    });

    test('permet de réessayer si les heures du dimanche sont encore présentes le lundi', () {
      final store = withClock(Clock.fixed(DateTime(2026, 12, 6)), () {
        return givenState().loggedInMiloUser().withComptageDesHeuresSuccess().spyStore();
      });
      withClock(Clock.fixed(DateTime(2026, 12, 7)), () {
        final vm = ComptageDesHeuresCardViewModel.create(store);
        expect(vm.displayState, DisplayState.FAILURE);
        expect(vm.profilCompteur, isNull);
        vm.retry();
        expect(store.dispatchedActions.single, isA<ComptageDesHeuresRequestAction>());
      });
    });

    test('should be content when comptage des heures is success', () {
      // Given
      final store = givenState().loggedInMiloUser().withComptageDesHeuresSuccess().store();

      // When
      final viewModel = ComptageDesHeuresCardViewModel.create(store);

      // Then
      expect(viewModel.displayState, DisplayState.CONTENT);
    });
  });

  test('0 to 5 hours should be encouraging', () {
    // Given
    final store = givenState()
        .loggedInMiloUser()
        .withComptageDesHeuresSuccess(
          comptageDesHeures: mockComptageDesHeures(
            nbHeuresValidees: 4,
            nbHeuresDeclarees: 4,
          ),
        )
        .store();

    // When
    final viewModel = ComptageDesHeuresCardViewModel.create(store);

    // Then
    expect(viewModel.title, "Bon début, continue comme ça\u{00A0}!\u{00A0}💪");
    expect(viewModel.pourcentageHeuresValidees, 0.26666666666666666);
    expect(viewModel.pourcentageHeuresDeclarees, 0.26666666666666666);
    expect(viewModel.heuresDeclarees, "4");
    expect(viewModel.heuresValidees, "4");
  });

  test('5 to 10 hours should be good but not great', () {
    // Given
    final store = givenState()
        .loggedInMiloUser()
        .withComptageDesHeuresSuccess(
          comptageDesHeures: mockComptageDesHeures(
            nbHeuresValidees: 9,
            nbHeuresDeclarees: 9,
          ),
        )
        .store();

    // When
    final viewModel = ComptageDesHeuresCardViewModel.create(store);

    // Then
    expect(viewModel.title, "Bon début, continue comme ça\u{00A0}!\u{00A0}💪");
    expect(viewModel.pourcentageHeuresValidees, 0.6);
    expect(viewModel.pourcentageHeuresDeclarees, 0.6);
    expect(viewModel.heuresDeclarees, "9");
    expect(viewModel.heuresValidees, "9");
  });

  test('10 to 15 hours should be great', () {
    // Given
    final store = givenState()
        .loggedInMiloUser()
        .withComptageDesHeuresSuccess(
          comptageDesHeures: mockComptageDesHeures(
            nbHeuresValidees: 14,
            nbHeuresDeclarees: 14,
          ),
        )
        .store();

    // When
    final viewModel = ComptageDesHeuresCardViewModel.create(store);

    // Then
    expect(viewModel.title, "Tu te rapproches de ton objectif : encore un petit effort\u{00A0}!\u{00A0}🌟");
    expect(viewModel.pourcentageHeuresValidees, 0.9333333333333333);
    expect(viewModel.pourcentageHeuresDeclarees, 0.9333333333333333);
    expect(viewModel.heuresDeclarees, "14");
    expect(viewModel.heuresValidees, "14");
  });

  test('15 hours should be top', () {
    // Given
    final store = givenState()
        .loggedInMiloUser()
        .withComptageDesHeuresSuccess(
          comptageDesHeures: mockComptageDesHeures(
            nbHeuresValidees: 15,
            nbHeuresDeclarees: 15,
          ),
        )
        .store();

    // When
    final viewModel = ComptageDesHeuresCardViewModel.create(store);

    // Then
    expect(viewModel.title, "🎉 Félicitations pour tes 15h d’activités \u{00A0}!");
    expect(viewModel.pourcentageHeuresValidees, 1);
    expect(viewModel.pourcentageHeuresDeclarees, 1);
    expect(viewModel.heuresDeclarees, "15");
    expect(viewModel.heuresValidees, "15");
  });

  test('15+ hours should be amazing', () {
    // Given
    final store = givenState()
        .loggedInMiloUser()
        .withComptageDesHeuresSuccess(
          comptageDesHeures: mockComptageDesHeures(
            nbHeuresValidees: 16,
            nbHeuresDeclarees: 16,
          ),
        )
        .store();

    // When
    final viewModel = ComptageDesHeuresCardViewModel.create(store);

    // Then
    expect(viewModel.title, "Objectif dépassé ! Bravo\u{00A0}👏");
    expect(viewModel.pourcentageHeuresValidees, 1);
    expect(viewModel.pourcentageHeuresDeclarees, 1);
    expect(viewModel.heuresDeclarees, "16");
    expect(viewModel.heuresValidees, "16");
  });

  test('heures en cours de calcul should be null when comptage des heures is not success', () {
    // Given
    final store = givenState().loggedInMiloUser().withComptageDesHeuresNotInitialized().store();

    // When
    final viewModel = ComptageDesHeuresCardViewModel.create(store);

    // Then
    expect(viewModel.heuresEnCoursDeCalcul, null);
  });

  test(
    'heures en cours de calcul should be 1 when comptage des heures is success and heures en cours de calcul is 1',
    () {
      // Given
      final store = givenState().loggedInMiloUser().withComptageDesHeuresSuccess(heuresEnCoursDeCalcul: 1).store();

      // When
      final viewModel = ComptageDesHeuresCardViewModel.create(store);

      // Then
      expect(
        viewModel.heuresEnCoursDeCalcul,
        "1 activité en cours de calcul.\nProchaine actualisation dans moins d’une heure",
      );
    },
  );

  test(
    'heures en cours de calcul should be 2 when comptage des heures is success and heures en cours de calcul is 2',
    () {
      // Given
      final store = givenState().loggedInMiloUser().withComptageDesHeuresSuccess(heuresEnCoursDeCalcul: 2).store();

      // When
      final viewModel = ComptageDesHeuresCardViewModel.create(store);

      // Then
      expect(
        viewModel.heuresEnCoursDeCalcul,
        "2 activités en cours de calcul.\nProchaine actualisation dans moins d’une heure",
      );
    },
  );
  group("view model", () {
    test("Seul le profil MiLo CEJ utilise le compteur en anneaux", () {
      for (final etat in [
        givenState().loggedInPoleEmploiUser(),
        givenState().loggedInUser(accompagnement: Accompagnement.rsaFranceTravail),
      ]) {
        final vm = ComptageDesHeuresCardViewModel.create(etat.withComptageDesHeuresSuccess().store());
        expect(vm.profilCompteur, isNull);
      }
    });

    test("l’erreur se distingue du chargement et permet de réessayer", () {
      final store = givenState().loggedInMiloUser().withComptageDesHeuresFailure().spyStore();
      final erreur = ComptageDesHeuresCardViewModel.create(store);
      expect(
        erreur,
        isNot(ComptageDesHeuresCardViewModel.create(givenState().withComptageDesHeuresNotInitialized().store())),
      );
      erreur.retry();
      expect(store.dispatchedActions.single, isA<ComptageDesHeuresRequestAction>());
    });

    test("donne les heures, l'objectif avec la date d'actualisation, et les activités en cours de calcul", () {
      final store = givenState()
          .loggedInMiloUser()
          .withComptageDesHeuresSuccess(
            comptageDesHeures: mockComptageDesHeures(nbHeuresDeclarees: 10, nbHeuresValidees: 5),
          )
          .store();
      final state = store.state.comptageDesHeuresState as ComptageDesHeuresSuccessState;
      final storeAvecCalcul = givenState()
          .loggedInMiloUser()
          .withDemoMode()
          .copyWith(comptageDesHeuresState: state.copyWith(heuresEnCoursDeCalcul: 2))
          .store();

      final viewModel = ComptageDesHeuresCardViewModel.create(store);
      final viewModelAvecCalcul = ComptageDesHeuresCardViewModel.create(storeAvecCalcul);

      expect(viewModel.profilCompteur, isNotNull);
      expect(viewModel.nbHeuresDeclarees, 10);
      expect(viewModel.nbHeuresValidees, 5);
      expect(viewModel.mention, startsWith("Objectif 15h · Actualisé "));
      expect(viewModel.heuresEnCoursDeCalculCourt, isNull);
      expect(viewModel.modeDemo, isFalse);
      expect(viewModelAvecCalcul.heuresEnCoursDeCalculCourt, "2 activités en cours de calcul");
      expect(viewModelAvecCalcul.modeDemo, isTrue);
    });
  });
}
