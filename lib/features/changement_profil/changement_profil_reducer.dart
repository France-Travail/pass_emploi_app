import 'package:pass_emploi_app/features/changement_profil/changement_profil_actions.dart';
import 'package:pass_emploi_app/features/changement_profil/changement_profil_state.dart';

ChangementProfilState changementProfilReducer(ChangementProfilState current, dynamic action) {
  if (action is ChangementProfilAAnnoncerAction) return ChangementProfilState(aAnnoncer: action.changement);
  if (action is ChangementProfilVuAction) return ChangementProfilState();
  return current;
}
