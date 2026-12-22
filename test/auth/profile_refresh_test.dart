import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/auth/auth_access_token_retriever.dart';
import 'package:pass_emploi_app/auth/auth_id_token.dart';
import 'package:pass_emploi_app/auth/auth_refresh_token_request.dart';
import 'package:pass_emploi_app/auth/auth_token_response.dart';
import 'package:pass_emploi_app/auth/auth_wrapper.dart';
import 'package:pass_emploi_app/auth/authenticator.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

import '../doubles/dummies.dart';
import '../doubles/fixtures.dart';
import '../doubles/mocks.dart';
import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';
import 'profile_token.dart';

void main() {
  late FlutterSecureStorageSpy storage;
  late MockAuthWrapper wrapper;
  late Authenticator authenticator;
  late AuthAccessTokenRetriever retriever;
  late Store<AppState> store;
  late AuthTokenResponse original;
  late Completer<void> started;
  late Completer<AuthTokenResponse> response;
  final changes = <UserProfileChangedAction>[];

  const candidat = 'ESPACE_CANDIDAT';
  const demandeur = 'DEMANDEUR_D_EMPLOI';

  AuthTokenResponse tokens(String dispositif, {String id = 'id'}) {
    return AuthTokenResponse(
      idToken: profileToken(
        userId: id,
        legacyStructure: 'FT_ESPACE_CANDIDAT',
        profile: {'structure': 'FRANCE_TRAVAIL', 'dispositif': dispositif},
        expiresAt: 4102444800,
      ),
      accessToken: 'access-$id-$dispositif',
      refreshToken: 'refresh-$id-$dispositif',
    );
  }

  Future<void> expectStored(AuthTokenResponse? expected) async {
    expect(await storage.read(key: 'idToken'), expected?.idToken);
    expect(await storage.read(key: 'accessToken'), expected?.accessToken);
    expect(await storage.read(key: 'refreshToken'), expected?.refreshToken);
  }

  setUpAll(() {
    registerFallbackValue(AuthRefreshTokenRequest('', '', '', '', ''));
  });

  setUp(() async {
    started = Completer<void>();
    response = Completer<AuthTokenResponse>();
    changes.clear();
    storage = FlutterSecureStorageSpy(delay: Duration.zero);
    wrapper = MockAuthWrapper();
    when(() => wrapper.refreshToken(any())).thenAnswer((_) {
      started.complete();
      return response.future;
    });
    final logout = DummyLogoutRepository()..setCacheManager(DummyPassEmploiCacheManager());
    authenticator = Authenticator(wrapper, logout, configuration(), storage);
    original = AuthTokenResponse(
      idToken: profileToken(legacyStructure: 'FT_ESPACE_CANDIDAT'),
      accessToken: 'access',
      refreshToken: 'refresh',
    );
    await authenticator.saveTokens(original);
    final user = AuthIdToken.parse(original.idToken).toUser();
    store = Store<AppState>(
      reducer,
      initialState: givenState().copyWith(loginState: LoginSuccessState(user)),
      middleware: [
        (store, action, next) {
          if (action is UserProfileChangedAction) changes.add(action);
          next(action);
        },
      ],
    );
    retriever = AuthAccessTokenRetriever(authenticator, MockRemoteConfigRepository(), storage)..setStore(store);
  });

  test('un seul changement pour deux requêtes simultanées et le nouveau profil est persisté', () async {
    final previous = store.state.user();
    final pending = Future.wait([retriever.accessToken(), retriever.accessToken()]);
    await started.future;
    final renewed = tokens(demandeur);
    response.complete(renewed);

    expect(await pending, everyElement(renewed.accessToken));
    expect(changes.single.previous, same(previous));
    expect(store.state.user()?.accompagnement, Accompagnement.ftDemandeurDEmploi);
    await expectStored(renewed);
  });

  test('la migration au claim userProfile à profil identique ne signale aucun changement', () async {
    final renewed = tokens(candidat);
    response.complete(renewed);
    expect(await retriever.accessToken(), renewed.accessToken);
    expect(changes, isEmpty);
    await expectStored(renewed);
  });

  test('un jeton de réponse pour un autre identifiant est refusé avant écriture', () async {
    final before = store.state.user();
    response.complete(tokens(demandeur, id: 'B'));
    expect(await authenticator.refreshStoredSession(), RefreshTokenStatus.GENERIC_ERROR);
    expect(store.state.user(), same(before));
    await expectStored(original);
  });

  test('un jeton illisible ne remplace pas le dernier profil valide', () async {
    response.complete(authTokenResponse());
    expect(await authenticator.refreshStoredSession(), RefreshTokenStatus.GENERIC_ERROR);
    await expectStored(original);
  });

  test('une reconnexion du même compte invalide le refresh de la session précédente', () async {
    final pending = retriever.accessToken();
    await started.future;
    final replacement = tokens(candidat);
    await authenticator.saveTokens(replacement);
    response.complete(tokens(demandeur));

    await expectLater(pending, throwsException);
    expect(changes, isEmpty);
    await expectStored(replacement);
  });

  test('un appel lancé avant le basculement Redux ne reçoit pas les jetons du nouveau compte', () async {
    final replacement = tokens(candidat, id: 'B');
    await authenticator.saveTokens(replacement);

    await expectLater(retriever.accessToken(), throwsException);
    expect(changes, isEmpty);
    await expectStored(replacement);
  });

  test('le jeton valide de B ne peut pas être transmis à une requête démarrée par A', () async {
    await authenticator.saveTokens(tokens(candidat));
    final pending = expectLater(retriever.accessToken(), throwsException);
    final replacement = tokens(demandeur, id: 'B');
    await authenticator.saveTokens(replacement);

    await pending;
    expect(store.state.user()?.id, 'id');
    expect(changes, isEmpty);
    await expectStored(replacement);
  });

  test('le jeton expiré de A ne peut pas provoquer un refresh de B pendant le basculement', () async {
    when(() => wrapper.refreshToken(any())).thenThrow(AuthWrapperRefreshTokenExpiredException('expired'));
    final pending = expectLater(retriever.accessToken(), throwsException);
    final replacement = tokens(demandeur, id: 'B');
    await authenticator.saveTokens(replacement);
    store.dispatch(LoginSuccessAction(AuthIdToken.parse(replacement.idToken).toUser()));

    await pending;
    expect(store.state.user()?.id, 'B');
    expect(changes, isEmpty);
    await expectStored(replacement);
    verifyNever(() => wrapper.refreshToken(any()));
  });

  test('la réponse tardive de A ne remplace ni les tokens ni le profil de B', () async {
    final pending = retriever.accessToken();
    await started.future;
    final replacement = tokens(candidat, id: 'B');
    await authenticator.saveTokens(replacement);
    final userB = AuthIdToken.parse(replacement.idToken).toUser();
    store.dispatch(LoginSuccessAction(userB));

    expect(await retriever.accessToken(), replacement.accessToken);
    response.complete(tokens(demandeur));

    await expectLater(pending, throwsException);
    expect(store.state.user(), same(userB));
    expect(changes, isEmpty);
    await expectStored(replacement);
  });

  test('un refresh terminé après déconnexion ne restaure aucune session', () async {
    final pending = retriever.accessToken();
    await started.future;
    store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
    await authenticator.logout('id', LogoutReason.userLogout);
    response.complete(tokens(demandeur));

    await expectLater(pending, throwsException);
    expect(store.state.user(), isNull);
    expect(changes, isEmpty);
    await expectStored(null);
  });
}
