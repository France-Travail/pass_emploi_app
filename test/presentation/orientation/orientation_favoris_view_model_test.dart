import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_state.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_favoris_view_model.dart';

import '../../doubles/orientation_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  final boulanger = mockPropositionMetier(id: "proposition-1", ordre: 1, codeRome: "D1102");
  final cuisinier = mockPropositionMetier(
    id: "proposition-2",
    ordre: 2,
    codeRome: "G1602",
    libelle: "Cuisinier / Cuisinière",
  );

  group("état d'affichage", () {
    for (final (state, expected) in [
      (OrientationFavorisNotInitializedState(), DisplayState.LOADING),
      (OrientationFavorisLoadingState(), DisplayState.LOADING),
      (OrientationFavorisFailureState(), DisplayState.FAILURE),
      (OrientationFavorisSuccessState([boulanger]), DisplayState.CONTENT),
      (OrientationFavorisSuccessState([]), DisplayState.EMPTY),
      (OrientationFavorisSuccessState([], dernierRetire: "Boulanger / Boulangère"), DisplayState.EMPTY),
    ]) {
      test(
        "${state.runtimeType} ${state is OrientationFavorisSuccessState ? state.metiers.length : ""} → $expected",
        () {
          final store = givenState().loggedInUser().copyWith(orientationFavorisState: state).store();

          expect(OrientationFavorisViewModel.create(store).displayState, expected);
        },
      );
    }
  });

  group("métiers", () {
    test("les favoris sont exposés dans l'ordre, numérotés à partir de 1", () {
      final store = givenState().loggedInUser().withOrientationFavoris([boulanger, cuisinier]).store();

      final viewModel = OrientationFavorisViewModel.create(store);

      expect(viewModel.metiers.map((metier) => metier.codeRome), ["D1102", "G1602"]);
      expect(viewModel.metiers.map((metier) => metier.numero), [1, 2]);
      expect(viewModel.metiers.first.libelle, "Boulanger / Boulangère");
      expect(viewModel.metiers.first.raisons, ["Cuisiner"]);
      expect(viewModel.metiers.first.codeCentreInteretPrincipal, "27");
    });

    test("hors succès, aucun métier", () {
      final store = givenState()
          .loggedInUser()
          .copyWith(orientationFavorisState: OrientationFavorisFailureState())
          .store();

      expect(OrientationFavorisViewModel.create(store).metiers, isEmpty);
    });
  });

  group("bandeau et erreur de retrait", () {
    test("le nom au masculin du dernier métier retiré et celui du retrait refusé sont exposés", () {
      final store = givenState()
          .loggedInUser()
          .withOrientationFavoris(
            [boulanger],
            dernierRetire: "Cuisinier / Cuisinière",
            dernierRetraitRefuse: "Jardinier / Jardinière",
          )
          .store();

      final viewModel = OrientationFavorisViewModel.create(store);

      expect(viewModel.dernierRetire, "Cuisinier");
      expect(viewModel.dernierRetraitRefuse, "Jardinier");
    });

    test("un libellé sans forme féminine est exposé tel quel", () {
      final store = givenState().loggedInUser().withOrientationFavoris([boulanger], dernierRetire: "Maçon").store();

      expect(OrientationFavorisViewModel.create(store).dernierRetire, "Maçon");
    });

    test("sans retrait, ni bandeau ni erreur", () {
      final store = givenState().loggedInUser().withOrientationFavoris([boulanger]).store();

      final viewModel = OrientationFavorisViewModel.create(store);

      expect(viewModel.dernierRetire, isNull);
      expect(viewModel.dernierRetraitRefuse, isNull);
    });
  });

  group("actions", () {
    test("retry demande le chargement des favoris", () {
      final store = StoreSpy.withState(givenState().loggedInUser());

      OrientationFavorisViewModel.create(store).retry();

      expect(store.dispatchedAction, isA<OrientationFavorisRequestAction>());
    });

    test("retirer demande le retrait du code ROME", () {
      final store = StoreSpy.withState(givenState().loggedInUser().withOrientationFavoris([boulanger]));

      OrientationFavorisViewModel.create(store).retirer("D1102");

      expect((store.dispatchedAction as OrientationFavoriRetirerAction).codeRome, "D1102");
    });

    test("fermerBandeau demande la fermeture du bandeau", () {
      final store = StoreSpy.withState(givenState().loggedInUser().withOrientationFavoris([boulanger]));

      OrientationFavorisViewModel.create(store).fermerBandeau();

      expect(store.dispatchedAction, isA<OrientationFavoriBandeauFermeAction>());
    });
  });
}
