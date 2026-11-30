import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/recherche_actions.dart';
import 'package:pass_emploi_app/features/recherche/recherche_state.dart';
import 'package:pass_emploi_app/models/location.dart';
import 'package:pass_emploi_app/poc_offres_emploi/filtres_poc_offres_emploi.dart';
import 'package:pass_emploi_app/presentation/checkbox_value_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

class OffreEmploiFiltresViewModel extends Equatable {
  final DisplayState displayState;
  final bool shouldDisplayDistanceFiltre;
  final bool shouldDisplayNonDistanceFiltres;
  final int initialDistanceValue;
  final bool? initialDebutantOnlyFiltre;
  final List<CheckboxValueViewModel<ContratFiltre>> contratFiltres;
  final List<CheckboxValueViewModel<DureeFiltre>> dureeFiltres;
  // POC offres d'emploi : tri, date de publication et « sans diplôme ni expérience », en mode démo seulement
  // (notre API ne les transmet pas encore à France Travail).
  final bool shouldDisplayPocFiltres;
  final bool pocTriProchesDisponible;
  final PocFiltresOffres initialPocFiltres;
  final Function(
    int? updatedDistanceValue,
    bool? debutantOnlyFiltre,
    List<CheckboxValueViewModel<ContratFiltre>>? contratFiltres,
    List<CheckboxValueViewModel<DureeFiltre>>? dureeFiltres, {
    PocFiltresOffres? pocFiltres,
  }) updateFiltres;

  OffreEmploiFiltresViewModel._({
    required this.displayState,
    required this.shouldDisplayDistanceFiltre,
    required this.shouldDisplayNonDistanceFiltres,
    required this.initialDistanceValue,
    required this.initialDebutantOnlyFiltre,
    required this.contratFiltres,
    required this.dureeFiltres,
    required this.updateFiltres,
    this.shouldDisplayPocFiltres = false,
    this.pocTriProchesDisponible = false,
    this.initialPocFiltres = const PocFiltresOffres(),
  });

  factory OffreEmploiFiltresViewModel.create(Store<AppState> store) {
    final state = store.state.rechercheEmploiState;
    final criteres = state.request?.criteres;
    final filtres = state.request?.filtres;
    final shouldDisplayNonDistanceFiltres = criteres != null ? !criteres.rechercheType.isOnlyAlternance() : true;
    return OffreEmploiFiltresViewModel._(
      displayState: _displayState(state),
      shouldDisplayDistanceFiltre: criteres?.location?.type == LocationType.COMMUNE,
      shouldDisplayNonDistanceFiltres: shouldDisplayNonDistanceFiltres,
      initialDistanceValue: filtres?.distance ?? EmploiFiltresRecherche.defaultDistanceValue,
      initialDebutantOnlyFiltre: filtres?.debutantOnly,
      contratFiltres: _contrat(filtres),
      dureeFiltres: _duree(filtres),
      shouldDisplayPocFiltres: store.state.demoState && shouldDisplayNonDistanceFiltres,
      pocTriProchesDisponible: criteres?.location?.type == LocationType.COMMUNE,
      initialPocFiltres: PocFiltresOffres(
        tri: filtres?.tri ?? TriOffres.recentes,
        publieeDepuis: filtres?.publieeDepuis,
        sansDiplomeNiExperience: filtres?.sansDiplomeNiExperience ?? false,
      ),
      updateFiltres: (updatedDistanceValue, debutantOnlyFiltre, contratFiltres, dureeFiltres, {pocFiltres}) {
        _dispatchUpdateFiltresAction(
          store,
          updatedDistanceValue,
          debutantOnlyFiltre,
          contratFiltres,
          dureeFiltres,
          pocFiltres,
        );
      },
    );
  }

  @override
  List<Object?> get props => [
        displayState,
        shouldDisplayDistanceFiltre,
        shouldDisplayNonDistanceFiltres,
        initialDistanceValue,
        initialDebutantOnlyFiltre,
        contratFiltres,
        dureeFiltres,
        shouldDisplayPocFiltres,
        pocTriProchesDisponible,
        initialPocFiltres,
      ];
}

List<CheckboxValueViewModel<DureeFiltre>> _duree(EmploiFiltresRecherche? filtres) {
  return [
    CheckboxValueViewModel(
      label: Strings.dureeTempsPleinLabel,
      value: DureeFiltre.temps_plein,
      isInitiallyChecked: filtres?.duree?.contains(DureeFiltre.temps_plein) ?? false,
    ),
    CheckboxValueViewModel(
      label: Strings.dureeTempsPartielLabel,
      value: DureeFiltre.temps_partiel,
      isInitiallyChecked: filtres?.duree?.contains(DureeFiltre.temps_partiel) ?? false,
    ),
  ];
}

List<CheckboxValueViewModel<ContratFiltre>> _contrat(EmploiFiltresRecherche? filtres) {
  return [
    CheckboxValueViewModel(
      label: Strings.contratCdiLabel,
      value: ContratFiltre.cdi,
      helpText: Strings.contratCdiTooltip,
      isInitiallyChecked: filtres?.contrat?.contains(ContratFiltre.cdi) ?? false,
    ),
    CheckboxValueViewModel(
      label: Strings.contratCddInterimSaisonnierLabel,
      value: ContratFiltre.cdd_interim_saisonnier,
      isInitiallyChecked: filtres?.contrat?.contains(ContratFiltre.cdd_interim_saisonnier) ?? false,
    ),
    CheckboxValueViewModel(
      label: Strings.contratAutreLabel,
      value: ContratFiltre.autre,
      helpText: Strings.contratAutreTooltip,
      isInitiallyChecked: filtres?.contrat?.contains(ContratFiltre.autre) ?? false,
    ),
  ];
}

DisplayState _displayState(RechercheState state) {
  return switch (state.status) {
    RechercheStatus.updateLoading => DisplayState.LOADING,
    RechercheStatus.success => DisplayState.CONTENT,
    _ => DisplayState.FAILURE,
  };
}

void _dispatchUpdateFiltresAction(
  Store<AppState> store,
  int? updatedDistanceValue,
  bool? debutantOnlyFiltre,
  List<CheckboxValueViewModel<ContratFiltre>>? contratFiltres,
  List<CheckboxValueViewModel<DureeFiltre>>? dureeFiltres,
  PocFiltresOffres? pocFiltres,
) {
  store.dispatch(
    RechercheUpdateFiltresAction<EmploiFiltresRecherche>(
      EmploiFiltresRecherche.withFiltres(
        distance: updatedDistanceValue,
        debutantOnly: debutantOnlyFiltre,
        contrat: contratFiltres?.map((e) => e.value).toList(),
        duree: dureeFiltres?.map((e) => e.value).toList(),
        // Le tri par défaut de notre API (les plus récentes) n'a pas besoin d'être envoyé.
        tri: pocFiltres != null && pocFiltres.tri != TriOffres.recentes ? pocFiltres.tri : null,
        publieeDepuis: pocFiltres?.publieeDepuis,
        sansDiplomeNiExperience: pocFiltres?.sansDiplomeNiExperience == true ? true : null,
      ),
    ),
  );
}
