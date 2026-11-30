import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/recherche/evenement_emploi/evenement_emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/recherche_actions.dart';
import 'package:pass_emploi_app/features/recherche/recherche_state.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_modalite.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_type.dart';
import 'package:pass_emploi_app/poc_evenements/filtres_poc_evenements.dart';
import 'package:pass_emploi_app/presentation/checkbox_value_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

/// POC événements : rayon, public et objectif, choisis dans les filtres du mode démo.
class PocFiltresPresDeChezMoi extends Equatable {
  final int rayon;
  final List<PublicEvenement> publics;
  final List<ObjectifEvenement> objectifs;

  const PocFiltresPresDeChezMoi({required this.rayon, required this.publics, required this.objectifs});

  @override
  List<Object?> get props => [rayon, publics, objectifs];
}

typedef UpdateFiltresEvenementEmploi = void Function(
  EvenementEmploiType? type,
  List<CheckboxValueViewModel<EvenementEmploiModalite>>? modalitesFiltres,
  DateTime? dateDebut,
  DateTime? dateFin, {
  PocFiltresPresDeChezMoi? poc,
});

class EvenementEmploiFiltresViewModel extends Equatable {
  final DisplayState displayState;
  final List<CheckboxValueViewModel<EvenementEmploiModalite>> modalitesFiltres;
  final EvenementEmploiType? initialTypeValue;
  final DateTime? initialDateDebut;
  final DateTime? initialDateFin;
  final UpdateFiltresEvenementEmploi updateFiltres;
  // POC événements (mode démo seulement).
  final bool afficherFiltresPoc;
  final int initialRayon;
  final List<CheckboxValueViewModel<PublicEvenement>> publicsFiltres;
  final List<CheckboxValueViewModel<ObjectifEvenement>> objectifsFiltres;

  EvenementEmploiFiltresViewModel._({
    required this.displayState,
    required this.modalitesFiltres,
    required this.initialTypeValue,
    required this.initialDateDebut,
    required this.initialDateFin,
    required this.updateFiltres,
    required this.afficherFiltresPoc,
    required this.initialRayon,
    required this.publicsFiltres,
    required this.objectifsFiltres,
  });

  factory EvenementEmploiFiltresViewModel.create(Store<AppState> store) {
    final state = store.state.rechercheEvenementEmploiState;
    final filtres = state.request?.filtres;
    return EvenementEmploiFiltresViewModel._(
      displayState: _displayState(state),
      modalitesFiltres: _modalitesFiltres(filtres),
      initialTypeValue: filtres?.type,
      initialDateDebut: filtres?.dateDebut,
      initialDateFin: filtres?.dateFin,
      updateFiltres: (type, modalitesFiltres, dateDebut, dateFin, {poc}) {
        _dispatchUpdateFiltresAction(store, type, modalitesFiltres, dateDebut, dateFin, poc);
      },
      afficherFiltresPoc: store.state.demoState,
      initialRayon: filtres?.rayon ?? rayonParDefautKm,
      publicsFiltres: [
        for (final public in PublicEvenement.values)
          CheckboxValueViewModel(
            label: public.libelle,
            value: public,
            isInitiallyChecked: filtres?.publics?.contains(public) == true,
          ),
      ],
      objectifsFiltres: [
        for (final objectif in ObjectifEvenement.values)
          CheckboxValueViewModel(
            label: objectif.libelle,
            value: objectif,
            isInitiallyChecked: filtres?.objectifs?.contains(objectif) == true,
          ),
      ],
    );
  }

  @override
  List<Object?> get props => [
    displayState,
    modalitesFiltres,
    initialDateDebut,
    initialDateFin,
    afficherFiltresPoc,
    initialRayon,
    publicsFiltres,
    objectifsFiltres,
  ];
}

DisplayState _displayState(RechercheState state) {
  return switch (state.status) {
    RechercheStatus.updateLoading => DisplayState.LOADING,
    RechercheStatus.success => DisplayState.CONTENT,
    _ => DisplayState.FAILURE,
  };
}

List<CheckboxValueViewModel<EvenementEmploiModalite>> _modalitesFiltres(EvenementEmploiFiltresRecherche? filtres) {
  return [
    CheckboxValueViewModel(
      label: Strings.evenementEmploiModaliteEnPhysique,
      value: EvenementEmploiModalite.enPhysique,
      isInitiallyChecked: filtres?.modalites?.contains(EvenementEmploiModalite.enPhysique) == true,
    ),
    CheckboxValueViewModel(
      label: Strings.evenementEmploiModaliteADistance,
      value: EvenementEmploiModalite.aDistance,
      isInitiallyChecked: filtres?.modalites?.contains(EvenementEmploiModalite.aDistance) == true,
    ),
  ];
}

void _dispatchUpdateFiltresAction(
  Store<AppState> store,
  EvenementEmploiType? updatedType,
  List<CheckboxValueViewModel<EvenementEmploiModalite>>? modalitesFiltres,
  DateTime? updatedDateDebut,
  DateTime? updatedDateFin,
  PocFiltresPresDeChezMoi? poc,
) {
  store.dispatch(
    RechercheUpdateFiltresAction<EvenementEmploiFiltresRecherche>(
      EvenementEmploiFiltresRecherche.withFiltres(
        type: updatedType,
        modalites: modalitesFiltres?.map((e) => e.value).toList(),
        dateDebut: updatedDateDebut,
        dateFin: updatedDateFin,
        rayon: poc?.rayon,
        publics: poc?.publics,
        objectifs: poc?.objectifs,
      ),
    ),
  );
}
