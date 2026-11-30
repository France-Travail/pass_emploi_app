import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_criteres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/recherche_actions.dart';
import 'package:pass_emploi_app/models/location.dart';
import 'package:pass_emploi_app/poc_offres_emploi/filtres_poc_offres_emploi.dart';
import 'package:pass_emploi_app/presentation/offre_emploi/offre_emploi_filtres_view_model.dart';
import 'package:pass_emploi_app/presentation/recherche/emploi/actions_recherche_emploi_view_model.dart';

import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  final criteresCommune = EmploiCriteresRecherche(
    keyword: 'vendeur',
    location: Location(libelle: 'Lyon', code: '69123', type: LocationType.COMMUNE),
    rechercheType: RechercheType.offreEmploiAndAlternance,
  );

  group('écran des filtres', () {
    test('les filtres du POC ne s’affichent qu’en mode démo', () {
      final horsDemo = givenState().successRechercheEmploiStateWithRequest(criteres: criteresCommune).store();
      final enDemo = givenState().withDemoMode().successRechercheEmploiStateWithRequest(criteres: criteresCommune).store();

      expect(OffreEmploiFiltresViewModel.create(horsDemo).shouldDisplayPocFiltres, isFalse);
      expect(OffreEmploiFiltresViewModel.create(enDemo).shouldDisplayPocFiltres, isTrue);
      expect(OffreEmploiFiltresViewModel.create(enDemo).pocTriProchesDisponible, isTrue);
    });

    test('pas de filtres du POC pour l’alternance', () {
      final store = givenState()
          .withDemoMode()
          .successRechercheEmploiStateWithRequest(
            criteres: EmploiCriteresRecherche(
              keyword: 'vendeur',
              location: null,
              rechercheType: RechercheType.onlyAlternance,
            ),
          )
          .store();

      expect(OffreEmploiFiltresViewModel.create(store).shouldDisplayPocFiltres, isFalse);
    });

    test('reprend les filtres du POC déjà choisis', () {
      final store = givenState()
          .withDemoMode()
          .successRechercheEmploiStateWithRequest(
            criteres: criteresCommune,
            filtres: EmploiFiltresRecherche.withFiltres(
              tri: TriOffres.proches,
              publieeDepuis: 7,
              sansDiplomeNiExperience: true,
            ),
          )
          .store();

      expect(
        OffreEmploiFiltresViewModel.create(store).initialPocFiltres,
        const PocFiltresOffres(tri: TriOffres.proches, publieeDepuis: 7, sansDiplomeNiExperience: true),
      );
    });

    test('envoie le tri, la date de publication et « sans diplôme ni expérience »', () {
      final store = StoreSpy();
      final viewModel = OffreEmploiFiltresViewModel.create(store);

      viewModel.updateFiltres(
        10,
        false,
        [],
        [],
        pocFiltres: const PocFiltresOffres(tri: TriOffres.pertinentes, publieeDepuis: 3, sansDiplomeNiExperience: true),
      );

      final action = store.dispatchedAction as RechercheUpdateFiltresAction<EmploiFiltresRecherche>;
      expect(action.filtres.tri, TriOffres.pertinentes);
      expect(action.filtres.publieeDepuis, 3);
      expect(action.filtres.sansDiplomeNiExperience, isTrue);
    });

    test('le tri par défaut (les plus récentes) n’est pas envoyé', () {
      final store = StoreSpy();
      final viewModel = OffreEmploiFiltresViewModel.create(store);

      viewModel.updateFiltres(10, false, [], [], pocFiltres: const PocFiltresOffres());

      final action = store.dispatchedAction as RechercheUpdateFiltresAction<EmploiFiltresRecherche>;
      expect(action.filtres.tri, isNull);
      expect(action.filtres.publieeDepuis, isNull);
      expect(action.filtres.sansDiplomeNiExperience, isNull);
    });
  });

  test('le compteur de filtres compte les filtres du POC, pas le tri par défaut', () {
    int? compte(EmploiFiltresRecherche filtres) => ActionsRechercheEmploiViewModel.create(
          givenState().successRechercheEmploiStateWithRequest(criteres: criteresCommune, filtres: filtres).store(),
        ).filtresCount;

    expect(compte(EmploiFiltresRecherche.withFiltres(tri: TriOffres.recentes)), isNull);
    expect(compte(EmploiFiltresRecherche.withFiltres(tri: TriOffres.proches)), 1);
    expect(
      compte(EmploiFiltresRecherche.withFiltres(publieeDepuis: 7, sansDiplomeNiExperience: true, debutantOnly: true)),
      3,
    );
  });
}
