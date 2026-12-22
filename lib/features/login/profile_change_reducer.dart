import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

bool profileChangeReducer(AppState state, dynamic action) {
  if (action is LoginSuccessAction || action is LoginLoadingAction || action is NotLoggedInAction) return false;
  if (action is UserProfileChangedAction) {
    return state.configurationState.getBrand().isCej && action.isFranceTravailStatusChange;
  }
  if (action is DismissProfileChangeAction && identical(state.user(), action.user)) return false;
  if (action is RestoreProfileChangeAction && identical(state.user(), action.user)) return true;
  return state.showProfileChange;
}
