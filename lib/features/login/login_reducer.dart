import 'package:pass_emploi_app/features/changement_profil/changement_profil_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';

LoginState loginReducer(LoginState current, dynamic action) {
  if (action is NotLoggedInAction) return UserNotLoggedInState();
  if (action is LoginLoadingAction) return LoginLoadingState();
  if (action is LoginFailureAction) return LoginGenericFailureState(action.message, mode: action.mode);
  if (action is LoginWrongDeviceClockAction) return LoginWrongDeviceClockState();
  if (action is LoginTooManyRequestsAction) return LoginTooManyRequestsState();
  if (action is LoginSuccessAction) return LoginSuccessState(action.user);
  if (action is ProfilModifieAction && current is LoginSuccessState) {
    return LoginSuccessState(
      current.user.copyWith(loginMode: action.loginMode, accompagnement: action.accompagnement),
    );
  }
  return current;
}
