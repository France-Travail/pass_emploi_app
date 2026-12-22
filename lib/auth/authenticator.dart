import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/auth/auth_id_token.dart';
import 'package:pass_emploi_app/auth/auth_refresh_token_request.dart';
import 'package:pass_emploi_app/auth/auth_token_request.dart';
import 'package:pass_emploi_app/auth/auth_token_response.dart';
import 'package:pass_emploi_app/auth/auth_wrapper.dart';
import 'package:pass_emploi_app/configuration/configuration.dart';
import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/repositories/auth/logout_repository.dart';
import 'package:pass_emploi_app/repositories/installation_id_repository.dart';
import 'package:synchronized/synchronized.dart';

const String _idTokenKey = "idToken";
const String _accessTokenKey = "accessToken";
const String _refreshTokenKey = "refreshToken";
const String _appAuthFlowMarkerStorageKey = "loginInProgress";

enum RefreshTokenStatus {
  SUCCESSFUL,
  SESSION_CHANGED,
  GENERIC_ERROR,
  USER_NOT_LOGGED_IN,
  NETWORK_UNREACHABLE,
  EXPIRED_REFRESH_TOKEN,
  TEMPORARILY_REFUSED,
}

enum AuthenticationMode { GENERIC, SIMILO, POLE_EMPLOI, INVITE, DEMO }

extension LoginModeAuthenticationMode on LoginMode {
  AuthenticationMode toAuthenticationMode() {
    return switch (this) {
      LoginMode.MILO => AuthenticationMode.SIMILO,
      LoginMode.POLE_EMPLOI => AuthenticationMode.POLE_EMPLOI,
      LoginMode.INVITE => AuthenticationMode.INVITE,
      LoginMode.DEMO_MILO => AuthenticationMode.DEMO,
      LoginMode.DEMO_PE => AuthenticationMode.DEMO,
    };
  }
}

const Map<String, String> similoParams = {"kc_idp_hint": "similo-jeune"};
const Map<String, String> poleEmploiParams = {"kc_idp_hint": "ft-beneficiaire"};

// Mode invité : Connect ne redirige vers aucun IDP externe, il fabrique une
// identité anonyme et renvoie directement les tokens.
const Map<String, String> inviteParams = {"kc_idp_hint": "invite"};

sealed class AuthenticatorResponse {}

class SuccessAuthenticatorResponse extends AuthenticatorResponse {
  final AuthTokenResponse? tokens;

  SuccessAuthenticatorResponse({this.tokens});
}

class CancelledAuthenticatorResponse extends AuthenticatorResponse {}

class WrongDeviceClockAuthenticatorResponse extends AuthenticatorResponse {}

/// Connect a refusé la connexion pour excès de requêtes (rate limit) : réessayer dans quelques minutes.
class TooManyRequestsAuthenticatorResponse extends AuthenticatorResponse {}

class FailureAuthenticatorResponse extends AuthenticatorResponse {
  final String message;

  FailureAuthenticatorResponse(this.message);
}

class Authenticator {
  final AuthWrapper _authWrapper;
  final LogoutRepository _logoutRepository;
  final Configuration _configuration;
  final FlutterSecureStorage _preferences;
  final Crashlytics? _crashlytics;
  final InstallationIdRepository? _installationIdRepository;

  // Le stockage sérialise chaque clé, pas l'ensemble des trois jetons.
  final Lock _tokenLock = Lock();
  int _sessionVersion = 0;

  Authenticator(
    this._authWrapper,
    this._logoutRepository,
    this._configuration,
    this._preferences, [
    this._crashlytics,
    this._installationIdRepository,
  ]);

  Future<AuthenticatorResponse> login(AuthenticationMode mode) async {
    final response = await loginWithoutSaving(mode);
    if (response is! SuccessAuthenticatorResponse) return response;
    try {
      await saveTokens(response.tokens!);
      return SuccessAuthenticatorResponse();
    } catch (e) {
      return FailureAuthenticatorResponse(e.toString());
    }
  }

  Future<AuthenticatorResponse> loginWithoutSaving(AuthenticationMode mode) async {
    await _persistAppAuthFlowMarker(mode);
    try {
      final tokens = await _authWrapper.login(
        AuthTokenRequest(
          _configuration.authClientId,
          _configuration.authLoginRedirectUrl,
          _configuration.authIssuer,
          _configuration.authScopes,
          _configuration.authClientSecret,
          await _buildLoginAdditionalParameters(mode),
        ),
      );
      return SuccessAuthenticatorResponse(tokens: tokens);
    } catch (e) {
      if (e is UserCanceledLoginException) return CancelledAuthenticatorResponse();
      if (e is AuthWrapperWrongDeviceClockException) return WrongDeviceClockAuthenticatorResponse();
      if (e is AuthWrapperLoginTemporarilyRefusedException) return TooManyRequestsAuthenticatorResponse();
      return FailureAuthenticatorResponse(e.toString());
    } finally {
      await _deleteAppAuthFlowMarker();
    }
  }

  int get sessionVersion => _sessionVersion;

  Future<void> saveTokens(AuthTokenResponse tokens) {
    _sessionVersion++;
    return _tokenLock.synchronized(() => _saveToken(tokens));
  }

  Future<void> reportInterruptedAppAuthFlowIfPresent() async {
    final String? persistedMarker = await _preferences.read(key: _appAuthFlowMarkerStorageKey);
    if (persistedMarker == null) return;
    await _deleteAppAuthFlowMarker();
    final markerParts = persistedMarker.split('|');
    final authenticationMode = markerParts.first;
    final flowStartedAtMillis = markerParts.length > 1 ? int.tryParse(markerParts[1]) : null;
    final elapsedSecondsSinceFlowStart = _elapsedSecondsSince(flowStartedAtMillis);
    _crashlytics?.setCustomKey('interrupted_login_mode', authenticationMode);
    _crashlytics?.setCustomKey('interrupted_login_elapsed_seconds', elapsedSecondsSinceFlowStart);
    _crashlytics?.recordNonNetworkException(
      'AppAuth flow marker persisted across app restart',
      StackTrace.current,
    );
  }

  Future<void> _persistAppAuthFlowMarker(AuthenticationMode mode) async {
    await _runIgnoringSecureStorageFailure(
      () => _preferences.write(
        key: _appAuthFlowMarkerStorageKey,
        value: _appAuthFlowMarkerValue(mode),
      ),
    );
  }

  Future<void> _deleteAppAuthFlowMarker() async {
    await _runIgnoringSecureStorageFailure(() => _preferences.delete(key: _appAuthFlowMarkerStorageKey));
  }

  Future<bool> isLoggedIn() async => await idToken() != null;

  Future<AuthIdToken?> idToken() => _tokenLock.synchronized(_readIdToken);

  Future<AuthIdToken?> _readIdToken() async {
    final String? idToken = await _preferences.read(key: _idTokenKey);
    if (idToken != null) {
      try {
        return AuthIdToken.parse(idToken);
      } catch (e, stack) {
        _crashlytics?.recordNonNetworkException("Corrupted ID token", stack);
        await _preferences.delete(key: _idTokenKey);
      }
    }
    return null;
  }

  Future<String?> accessToken() => _tokenLock.synchronized(() => _preferences.read(key: _accessTokenKey));

  Future<RefreshTokenStatus> refreshStoredSession() async {
    final session = _sessionVersion;
    final refreshToken = await _tokenLock.synchronized(() => _preferences.read(key: _refreshTokenKey));
    if (session != _sessionVersion) return RefreshTokenStatus.SESSION_CHANGED;
    if (refreshToken == null) {
      return RefreshTokenStatus.USER_NOT_LOGGED_IN;
    }

    try {
      final AuthTokenResponse response = await _exchangeRefreshToken(refreshToken);
      return await _applyRefresh(session, refreshToken, response);
    } on AuthWrapperNetworkException {
      return RefreshTokenStatus.NETWORK_UNREACHABLE;
    } on AuthWrapperRefreshTokenExpiredException {
      return _applyRefresh(session, refreshToken, null);
    } on AuthWrapperRefreshTemporarilyRefusedException {
      return RefreshTokenStatus.TEMPORARILY_REFUSED;
    } on AuthWrapperRefreshTokenException {
      return RefreshTokenStatus.GENERIC_ERROR;
    }
  }

  Future<RefreshTokenStatus> _applyRefresh(int session, String refreshToken, AuthTokenResponse? response) {
    return _tokenLock.synchronized(() async {
      if (session != _sessionVersion) return RefreshTokenStatus.SESSION_CHANGED;
      if (await _preferences.read(key: _refreshTokenKey) != refreshToken) return RefreshTokenStatus.SUCCESSFUL;
      if (response == null) {
        await _deleteToken();
        return RefreshTokenStatus.EXPIRED_REFRESH_TOKEN;
      }
      final current = await _readIdToken();
      if (!_matchesCurrentAccount(current, response)) return RefreshTokenStatus.GENERIC_ERROR;
      await _saveToken(response);
      return RefreshTokenStatus.SUCCESSFUL;
    });
  }

  bool _matchesCurrentAccount(AuthIdToken? current, AuthTokenResponse response) {
    try {
      final refreshed = AuthIdToken.parse(response.idToken);
      return refreshed.userId == current?.userId && refreshed.hasKnownProfile;
    } on Object {
      return false;
    }
  }

  Future<AuthTokenResponse> _exchangeRefreshToken(String refreshToken) {
    return _authWrapper.refreshToken(
      AuthRefreshTokenRequest(
        _configuration.authClientId,
        _configuration.authLoginRedirectUrl,
        _configuration.authIssuer,
        refreshToken,
        _configuration.authClientSecret,
      ),
    );
  }

  Future<bool> logout(String userId, LogoutReason reason) async {
    final session = ++_sessionVersion;
    final String? refreshToken = await _preferences.read(key: _refreshTokenKey);
    if (refreshToken != null) {
      await _logoutRepository.logout(refreshToken, userId, reason);
    }
    await _tokenLock.synchronized(() async {
      if (session == _sessionVersion) await _deleteToken();
    });
    return true;
  }

  Future<void> _saveToken(AuthTokenResponse response) async {
    await _preferences.write(key: _refreshTokenKey, value: response.refreshToken);
    await _preferences.write(key: _accessTokenKey, value: response.accessToken);
    await _preferences.write(key: _idTokenKey, value: response.idToken);
  }

  Future<void> _deleteToken() async {
    await _preferences.delete(key: _idTokenKey);
    await _preferences.delete(key: _accessTokenKey);
    await _preferences.delete(key: _refreshTokenKey);
  }

  Future<Map<String, String>?> _buildLoginAdditionalParameters(AuthenticationMode mode) async {
    Map<String, String>? idpHintParameters;
    if (mode == AuthenticationMode.SIMILO) idpHintParameters = similoParams;
    if (mode == AuthenticationMode.POLE_EMPLOI) idpHintParameters = poleEmploiParams;
    if (mode == AuthenticationMode.INVITE) idpHintParameters = inviteParams;

    final parameters = {...?idpHintParameters, 'application': _applicationName()};

    final installationId = await _readInstallationIdForLogin();
    if (installationId == null) return parameters;
    return {...parameters, 'installation_id': installationId};
  }

  String _applicationName() {
    switch (_configuration.brand) {
      case Brand.cej:
        return '1j1s';
      case Brand.passEmploi:
        return 'pass-emploi';
    }
  }

  Future<String?> _readInstallationIdForLogin() async {
    try {
      return await _installationIdRepository?.getInstallationId();
    } on Object {
      return null;
    }
  }

  String _appAuthFlowMarkerValue(AuthenticationMode mode) {
    return '${mode.name}|${DateTime.now().millisecondsSinceEpoch}';
  }

  String _elapsedSecondsSince(int? startedAtMillis) {
    if (startedAtMillis == null) return 'unknown';
    return ((DateTime.now().millisecondsSinceEpoch - startedAtMillis) ~/ 1000).toString();
  }

  Future<void> _runIgnoringSecureStorageFailure(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // Ignore secure storage failure
    }
  }
}
