import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

ProfileChangeState profileChangeReducer(AppState state, dynamic action) {
  if (action is LoginSuccessAction || action is LoginLoadingAction || action is NotLoggedInAction) {
    return ProfileChangeState.none;
  }
  if (action is UserProfileChangedAction) {
    return state.configurationState.getBrand().isCej && action.isFranceTravailStatusChange
        ? ProfileChangeState.pending
        : ProfileChangeState.none;
  }
  if (action is DismissProfileChangeAction && state.showProfileChange && identical(state.user(), action.user)) {
    return ProfileChangeState.dismissed;
  }
  if (action is RestoreProfileChangeAction && identical(state.user(), action.user)) return ProfileChangeState.pending;
  return state.profileChangeState;
}
