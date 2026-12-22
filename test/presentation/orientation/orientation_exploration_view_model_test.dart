import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';

import '../../doubles/orientation_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  final codes = ["27", "14", "17"];

  group("état d'affichage", () {
    for (final (state, expected) in [
      (OrientationExplorationNotInitializedState(), DisplayState.LOADING),
      (OrientationExplorationLoadingState(), DisplayState.LOADING),
      (OrientationExplorationFailureState(), DisplayState.FAILURE),
      (OrientationExplorationSuccessState(mockOrientationExploration()), DisplayState.CONTENT),
    ]) {
      test("${state.runtimeType} → $expected", () {
        final store = givenState().loggedInUser().copyWith(orientationExplorationState: state).store();

        expect(OrientationExplorationViewModel.create(store, codes).displayState, expected);
      });
    }
  });

  group("pile", () {
    test("la carte courante et la suivante suivent l'index, numérotées à partir de 1", () {
      final store = givenState()
          .loggedInUser()
          .withOrientationExploration(mockOrientationExploration(), indexCourant: 1)
          .store();

      final viewModel = OrientationExplorationViewModel.create(store, codes);

      expect(viewModel.courant?.idProposition, "proposition-2");
      expect(viewModel.courant?.numero, 2);
      expect(viewModel.suivant?.idProposition, "proposition-3");
      expect(viewModel.isTerminee, isFalse);
    });

    test("le compteur lit la taille de la pile", () {
      final store = givenState()
          .loggedInUser()
          .withOrientationExploration(mockOrientationExploration(nombrePropositions: 7), indexCourant: 2)
          .store();

      expect(OrientationExplorationViewModel.create(store, codes).compteur, "Métier 3 sur 7");
    });

    test("après la dernière carte, plus de carte et l'exploration est terminée", () {
      final store = givenState()
          .loggedInUser()
          .withOrientationExploration(mockOrientationExploration(nombrePropositions: 2), indexCourant: 2)
          .store();

      final viewModel = OrientationExplorationViewModel.create(store, codes);

      expect(viewModel.courant, isNull);
      expect(viewModel.suivant, isNull);
      expect(viewModel.isTerminee, isTrue);
    });

    test("pendant le chargement, l'exploration n'est pas terminée", () {
      final store = givenState()
          .loggedInUser()
          .copyWith(orientationExplorationState: OrientationExplorationLoadingState())
          .store();

      expect(OrientationExplorationViewModel.create(store, codes).isTerminee, isFalse);
    });
  });

  group("actions", () {
    test("réessayer redemande les métiers avec les mêmes centres d'intérêt", () {
      final store = StoreSpy.withState(
        givenState().loggedInUser().copyWith(
          orientationExplorationState: OrientationExplorationFailureState(),
        ),
      );

      OrientationExplorationViewModel.create(store, codes).retry();

      final action = store.dispatchedAction as OrientationExplorationRequestAction;
      expect(action.codesCentreInteret, codes);
    });

    test("décider envoie la décision sur la proposition", () {
      final store = StoreSpy.withState(
        givenState().loggedInUser().withOrientationExploration(mockOrientationExploration()),
      );

      OrientationExplorationViewModel.create(store, codes).decide("proposition-1", DecisionProposition.passe);

      final action = store.dispatchedAction as OrientationExplorationDecisionAction;
      expect(action.idProposition, "proposition-1");
      expect(action.decision, DecisionProposition.passe);
    });
  });

  group("métier", () {
    OrientationMetierViewModel metier(PropositionMetier proposition) =>
        OrientationMetierViewModel.from(proposition, numero: 1);

    test("la première ligne de la définition est l'accroche, les suivantes les activités", () {
      final viewModel = metier(mockPropositionMetier(definition: "Accroche.\nActivité 1.\n\n  Activité 2.  \n"));

      expect(viewModel.accroche, "Accroche.");
      expect(viewModel.activites, ["Activité 1.", "Activité 2."]);
    });

    test("une définition d'une seule ligne n'a pas d'accroche", () {
      final viewModel = metier(mockPropositionMetier(definition: "Une seule phrase."));

      expect(viewModel.accroche, isNull);
      expect(viewModel.activites, ["Une seule phrase."]);
    });

    test("la carte montre 3 activités au plus, le détail toutes", () {
      final viewModel = metier(mockPropositionMetier(definition: "Accroche\nA\nB\nC\nD"));

      expect(viewModel.activitesCarte, ["A", "B", "C"]);
      expect(viewModel.activites, ["A", "B", "C", "D"]);
    });

    test("contextes : horaires puis conditions de travail, 2 au plus sur la carte", () {
      final viewModel = metier(
        mockPropositionMetier(
          contextesTravail: [
            ContexteTravail(categorie: CategorieContexteTravail.conditionsTravail, libelle: "Station debout"),
            ContexteTravail(categorie: CategorieContexteTravail.autre, libelle: "Salarié"),
            ContexteTravail(categorie: CategorieContexteTravail.horaireEtDureeTravail, libelle: "Travail de nuit"),
            ContexteTravail(categorie: CategorieContexteTravail.typeStructureAccueil, libelle: "Commerce"),
            ContexteTravail(categorie: CategorieContexteTravail.horaireEtDureeTravail, libelle: "Week-ends"),
          ],
        ),
      );

      expect(viewModel.contextes, ["Travail de nuit", "Week-ends", "Station debout"]);
      expect(viewModel.chipsCarte, ["Travail de nuit", "Week-ends"]);
      expect(viewModel.lieux, ["Commerce"]);
    });

    test("raisons : les libellés des pastilles choisies", () {
      final viewModel = metier(
        mockPropositionMetier(
          raisons: [
            RaisonProposition(codeCentreInteret: "27", libelle: "Cuisiner"),
            RaisonProposition(codeCentreInteret: "14", libelle: "Travailler de mes mains"),
          ],
        ),
      );

      expect(viewModel.raisons, ["Cuisiner", "Travailler de mes mains"]);
    });

    test("un accès à l'emploi vide est masqué", () {
      expect(metier(mockPropositionMetier(accesEmploi: "  ")).accesEmploi, isNull);
      expect(metier(mockPropositionMetier(accesEmploi: null)).accesEmploi, isNull);
    });
  });
}
