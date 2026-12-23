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
      (OrientationExplorationSuccessState(mockOrientationExploration(nombrePropositions: 0)), DisplayState.EMPTY),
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

    test("sans aucune proposition, l'exploration est vide et n'est pas terminée", () {
      final store = givenState()
          .loggedInUser()
          .withOrientationExploration(mockOrientationExploration(nombrePropositions: 0))
          .store();

      final viewModel = OrientationExplorationViewModel.create(store, codes);

      expect(viewModel.displayState, DisplayState.EMPTY);
      expect(viewModel.courant, isNull);
      expect(viewModel.isTerminee, isFalse);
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

      final decided = OrientationExplorationViewModel.create(
        store,
        codes,
      ).decide("proposition-1", DecisionProposition.passe);

      expect(decided, isTrue);
      final action = store.dispatchedAction as OrientationExplorationDecisionAction;
      expect(action.idProposition, "proposition-1");
      expect(action.decision, DecisionProposition.passe);
    });
  });

  test("décider sur une autre carte que la courante ne dispatch rien", () {
    final store = StoreSpy.withState(
      givenState().loggedInUser().withOrientationExploration(mockOrientationExploration(), indexCourant: 1),
    );

    final decided = OrientationExplorationViewModel.create(
      store,
      codes,
    ).decide("proposition-1", DecisionProposition.aime);

    expect(decided, isFalse);
    expect(store.dispatchedActions.whereType<OrientationExplorationDecisionAction>(), isEmpty);
  });

  group("fin d'exploration", () {
    final propositions = mockOrientationExploration(nombrePropositions: 2);

    OrientationExplorationViewModel viewModelOf(OrientationExplorationState state) {
      final store = givenState().loggedInUser().copyWith(orientationExplorationState: state).store();
      return OrientationExplorationViewModel.create(store, codes);
    }

    test("n'existe pas tant que des cartes restent", () {
      final viewModel = viewModelOf(OrientationExplorationSuccessState(propositions, indexCourant: 1));

      expect(viewModel.finExploration, isNull);
    });

    test("n'existe pas sans aucune proposition", () {
      final viewModel = viewModelOf(
        OrientationExplorationSuccessState(mockOrientationExploration(nombrePropositions: 0)),
      );

      expect(viewModel.finExploration, isNull);
    });

    test("n'existe pas pendant le chargement ni en échec de création", () {
      expect(viewModelOf(OrientationExplorationLoadingState()).finExploration, isNull);
      expect(viewModelOf(OrientationExplorationFailureState()).finExploration, isNull);
    });

    test("attend le résultat une fois les cartes décidées", () {
      final viewModel = viewModelOf(OrientationExplorationSuccessState(propositions, indexCourant: 2));

      expect(viewModel.finExploration, FinExplorationEnAttente());
    });

    test("est en échec quand le résultat n'a pas pu être obtenu", () {
      final viewModel = viewModelOf(
        OrientationExplorationSuccessState(propositions, indexCourant: 2, resultatEnEchec: true),
      );

      expect(viewModel.finExploration, FinExplorationEnEchec());
    });

    test("donne les métiers retenus, numérotés dans l'ordre", () {
      final viewModel = viewModelOf(
        OrientationExplorationSuccessState(
          propositions,
          indexCourant: 2,
          metiersRetenus: [
            mockPropositionMetier(id: "proposition-2", ordre: 2),
            mockPropositionMetier(id: "proposition-1"),
          ],
        ),
      );

      final finExploration = viewModel.finExploration as FinExplorationRetenus;
      expect(finExploration.metiers.map((metier) => metier.idProposition), ["proposition-2", "proposition-1"]);
      expect(finExploration.metiers.map((metier) => metier.numero), [1, 2]);
    });

    test("donne une liste vide quand aucun métier n'est retenu", () {
      final viewModel = viewModelOf(
        OrientationExplorationSuccessState(propositions, indexCourant: 2, metiersRetenus: const []),
      );

      expect(viewModel.finExploration, FinExplorationRetenus(const []));
    });

    test("renvoyer redemande le résultat", () {
      final store = StoreSpy.withState(
        givenState().loggedInUser().copyWith(
          orientationExplorationState: OrientationExplorationSuccessState(
            propositions,
            indexCourant: 2,
            resultatEnEchec: true,
          ),
        ),
      );

      OrientationExplorationViewModel.create(store, codes).resend();

      expect(store.dispatchedAction, isA<OrientationExplorationResendAction>());
    });
  });

  group("annonce d'une décision", () {
    test("dit la décision, puis le compteur et le nom du métier suivant", () {
      final store = givenState().loggedInUser().withOrientationExploration(mockOrientationExploration()).store();
      final viewModel = OrientationExplorationViewModel.create(store, codes);

      expect(
        viewModel.announceDecision(viewModel.courant!, DecisionProposition.aime),
        "Boulanger / Boulangère : j'aime. Métier 2 sur 3 : Boulanger / Boulangère",
      );
    });

    test("sur la dernière carte, dit seulement la décision", () {
      final store = givenState()
          .loggedInUser()
          .withOrientationExploration(mockOrientationExploration(nombrePropositions: 2), indexCourant: 1)
          .store();
      final viewModel = OrientationExplorationViewModel.create(store, codes);

      expect(
        viewModel.announceDecision(viewModel.courant!, DecisionProposition.passe),
        "Boulanger / Boulangère : je passe",
      );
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

    test("une définition d'une seule ligne est gardée comme accroche, sans activité", () {
      final viewModel = metier(mockPropositionMetier(definition: "Une seule phrase."));

      expect(viewModel.accroche, "Une seule phrase.");
      expect(viewModel.activites, isEmpty);
    });

    test("une définition vide n'a ni accroche ni activité", () {
      final viewModel = metier(mockPropositionMetier(definition: ""));

      expect(viewModel.accroche, isNull);
      expect(viewModel.activites, isEmpty);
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

    test("le centre d'intérêt principal est celui de la première raison, absent sans raison", () {
      final avecRaisons = metier(
        mockPropositionMetier(
          raisons: [
            RaisonProposition(codeCentreInteret: "17", libelle: "M'occuper d'animaux"),
            RaisonProposition(codeCentreInteret: "27", libelle: "Cuisiner"),
          ],
        ),
      );

      expect(avecRaisons.codeCentreInteretPrincipal, "17");
      expect(metier(mockPropositionMetier(raisons: [])).codeCentreInteretPrincipal, isNull);
    });

    test("un accès à l'emploi vide est masqué", () {
      expect(metier(mockPropositionMetier(accesEmploi: "  ")).accesEmploi, isNull);
      expect(metier(mockPropositionMetier(accesEmploi: null)).accesEmploi, isNull);
    });
  });
}
