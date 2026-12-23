import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_state.dart';

OrientationFavorisState orientationFavorisReducer(OrientationFavorisState current, dynamic action) {
  if (action is OrientationFavorisLoadingAction) return OrientationFavorisLoadingState();
  if (action is OrientationFavorisFailureAction) return OrientationFavorisFailureState();
  if (action is OrientationFavorisSuccessAction) return OrientationFavorisSuccessState(action.metiers);
  if (action is OrientationFavoriRetirerAction) return _retirer(current, action);
  if (action is OrientationFavoriRetraitFailureAction) return _remettre(current, action);
  if (action is OrientationFavoriBandeauFermeAction) return _fermerBandeau(current);
  return current;
}

OrientationFavorisState _retirer(OrientationFavorisState current, OrientationFavoriRetirerAction action) {
  if (current is! OrientationFavorisSuccessState) return current;
  final retire = current.metiers.where((metier) => metier.codeRome == action.codeRome).firstOrNull;
  if (retire == null) return current;
  return OrientationFavorisSuccessState(
    current.metiers.where((metier) => metier != retire).toList(),
    dernierRetire: retire.libelle,
  );
}

OrientationFavorisState _remettre(OrientationFavorisState current, OrientationFavoriRetraitFailureAction action) {
  if (current is! OrientationFavorisSuccessState) return current;
  if (current.metiers.any((metier) => metier.codeRome == action.metier.codeRome)) return current;
  final position = current.metiers.indexWhere((metier) => metier.ordre > action.metier.ordre);
  final metiers = [...current.metiers]..insert(position == -1 ? current.metiers.length : position, action.metier);
  return OrientationFavorisSuccessState(
    metiers,
    dernierRetire: current.dernierRetire == action.metier.libelle ? null : current.dernierRetire,
    dernierRetraitRefuse: action.metier.libelle,
  );
}

OrientationFavorisState _fermerBandeau(OrientationFavorisState current) {
  if (current is! OrientationFavorisSuccessState) return current;
  return OrientationFavorisSuccessState(current.metiers, dernierRetraitRefuse: current.dernierRetraitRefuse);
}
