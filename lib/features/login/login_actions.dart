import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/user.dart';

enum LogoutReason {
  userLogout,
  apiResponse401,
  expiredRefreshToken,
  accountSuppression,
  cguRefused,
  tooMany401,
  tooManyRefreshGenericErrors,
}

extension LoginModeModeExtension on LoginMode {
  bool isDemo() => this == LoginMode.DEMO_PE || this == LoginMode.DEMO_MILO;
}

class TokenRefreshGenericErrorAction {
  final int consecutiveFailures;

  TokenRefreshGenericErrorAction(this.consecutiveFailures);

  @override
  String toString() => 'TokenRefreshFailedAction(consecutive: $consecutiveFailures)';
}

class TokenRefreshTemporarilyRefusedAction {
  final DateTime retryNotBefore;

  TokenRefreshTemporarilyRefusedAction(this.retryNotBefore);

  @override
  String toString() => 'TokenRefreshTemporarilyRefusedAction(retryNotBefore: $retryNotBefore)';
}

class LoginRequestAction {}

class LoginLoadingAction {}

class TryConnectChatAgainAction {}

class LoginSuccessAction {
  final User user;

  LoginSuccessAction(this.user);
}

class UserProfileChangedAction {
  final User previous;
  final User current;

  UserProfileChangedAction(this.previous, this.current);

  bool appliesTo(User? user) {
    return identical(user, previous) &&
        previous.id == current.id &&
        (previous.loginMode != current.loginMode || previous.accompagnement != current.accompagnement);
  }

  bool get isFranceTravailStatusChange {
    if (previous.loginMode != LoginMode.POLE_EMPLOI || current.loginMode != LoginMode.POLE_EMPLOI) return false;
    return switch ((previous.accompagnement, current.accompagnement)) {
      (Accompagnement.ftEspaceCandidat, Accompagnement.ftDemandeurDEmploi) ||
      (Accompagnement.ftDemandeurDEmploi, Accompagnement.ftEspaceCandidat) => true,
      _ => false,
    };
  }
}

class DismissProfileChangeAction {
  final User user;

  DismissProfileChangeAction(this.user);
}

class RestoreProfileChangeAction {
  final User user;

  RestoreProfileChangeAction(this.user);
}

class LoginFailureAction {
  final String message;
  final LoginMode? mode;

  LoginFailureAction(this.message, {this.mode});
}

class LoginWrongDeviceClockAction {}

class LoginTooManyRequestsAction {}

class NotLoggedInAction {}

class RequestLoginAction {
  final LoginMode mode;

  RequestLoginAction(this.mode);
}

class RequestLogoutAction {
  final LogoutReason reason;

  RequestLogoutAction(this.reason);
}
