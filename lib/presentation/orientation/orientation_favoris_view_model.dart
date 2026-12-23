import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_state.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_nom_au_masculin.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

class OrientationFavorisViewModel extends Equatable {
  final DisplayState displayState;
  final List<OrientationMetierViewModel> metiers;
  final String? dernierRetire;
  final String? dernierRetraitRefuse;
  final void Function() retry;
  final void Function(String codeRome) retirer;
  final void Function() fermerBandeau;

  const OrientationFavorisViewModel({
    required this.displayState,
    required this.metiers,
    required this.dernierRetire,
    required this.dernierRetraitRefuse,
    required this.retry,
    required this.retirer,
    required this.fermerBandeau,
  });

  factory OrientationFavorisViewModel.create(Store<AppState> store) {
    final state = store.state.orientationFavorisState;
    final success = state is OrientationFavorisSuccessState ? state : null;
    return OrientationFavorisViewModel(
      displayState: switch (state) {
        OrientationFavorisSuccessState() when state.metiers.isEmpty => DisplayState.EMPTY,
        OrientationFavorisSuccessState() => DisplayState.CONTENT,
        OrientationFavorisFailureState() => DisplayState.FAILURE,
        OrientationFavorisLoadingState() || OrientationFavorisNotInitializedState() => DisplayState.LOADING,
      },
      metiers: [
        for (final (index, metier) in (success?.metiers ?? []).indexed)
          OrientationMetierViewModel.from(metier, numero: index + 1),
      ],
      dernierRetire: nomAuMasculin(success?.dernierRetire),
      dernierRetraitRefuse: nomAuMasculin(success?.dernierRetraitRefuse),
      retry: () => store.dispatch(OrientationFavorisRequestAction()),
      retirer: (codeRome) => store.dispatch(OrientationFavoriRetirerAction(codeRome)),
      fermerBandeau: () => store.dispatch(OrientationFavoriBandeauFermeAction()),
    );
  }

  @override
  List<Object?> get props => [displayState, metiers, dernierRetire, dernierRetraitRefuse];
}
