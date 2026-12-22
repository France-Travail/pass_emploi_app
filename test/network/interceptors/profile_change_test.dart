import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/auth/auth_access_token_retriever.dart';
import 'package:pass_emploi_app/auth/auth_id_token.dart';
import 'package:pass_emploi_app/auth/auth_refresh_token_request.dart';
import 'package:pass_emploi_app/auth/auth_token_response.dart';
import 'package:pass_emploi_app/auth/authenticator.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/network/interceptors/auth_interceptor.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:redux/redux.dart';

import '../../auth/profile_token.dart';
import '../../doubles/dummies.dart';
import '../../doubles/fixtures.dart';
import '../../doubles/mocks.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  setUpAll(() => registerFallbackValue(AuthRefreshTokenRequest('', '', '', '', '')));

  for (final wasRegistered in [true, false]) {
    for (final concurrent in [true, false]) {
      test(
        'coche annulée au changement de profil (inscrit : $wasRegistered, renouvellement parallèle : $concurrent)',
        () async {
          final storage = FlutterSecureStorageSpy(delay: Duration.zero);
          final wrapper = MockAuthWrapper();
          final auth = Authenticator(
            wrapper,
            DummyLogoutRepository(),
            configuration(),
            storage,
          );
          final initial = _tokens(registered: wasRegistered, expired: true);
          final refreshed = _tokens(registered: !wasRegistered, expired: false);
          await auth.saveTokens(initial);
          when(() => wrapper.refreshToken(any())).thenAnswer((_) async => refreshed);

          final owner = AuthIdToken.parse(initial.idToken).toUser();
          final store = Store<AppState>(
            reducer,
            initialState: givenState().copyWith(
              loginState: LoginSuccessState(owner),
            ),
          );
          final retriever = AuthAccessTokenRetriever(
            auth,
            MockRemoteConfigRepository(),
            storage,
          )..setStore(store);
          final sent = <RequestOptions>[];
          final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid'));
          dio.interceptors.add(AuthInterceptor(retriever));
          dio.interceptors.add(
            InterceptorsWrapper(
              onRequest: (options, handler) {
                sent.add(options);
                handler.resolve(
                  Response(requestOptions: options, statusCode: 200),
                );
              },
            ),
          );
          final repository = ActionPlanRepository(dio, storage);

          Future<void> check({required bool registered}) async {
            final session = store.state.loginState;
            bool isCurrent() => identical(session, store.state.loginState);
            if (registered) {
              await repository.sendDeclaration(
                owner.id,
                'cv',
                isCurrent: isCurrent,
                date: DateTime(2026, 12, 1),
              );
            } else {
              await repository.sendDone(
                owner.id,
                'cv',
                isCurrent: isCurrent,
                done: true,
              );
            }
          }

          final pending = check(registered: wasRegistered);
          if (concurrent) await retriever.accessToken();
          await pending;
          expect(
            store.state.user(),
            AuthIdToken.parse(refreshed.idToken).toUser(),
          );
          expect(sent, isEmpty);

          await check(registered: !wasRegistered);
          expect(sent.single.method, 'PATCH');
          expect(sent.single.headers['Authorization'], 'Bearer nouveau');
          expect((sent.single.data as Map).containsKey('date'), !wasRegistered);
        },
      );
    }
  }
}

AuthTokenResponse _tokens({required bool registered, required bool expired}) {
  return AuthTokenResponse(
    idToken: profileToken(
      profile: {'structure': 'FRANCE_TRAVAIL', 'dispositif': registered ? 'DEMANDEUR_D_EMPLOI' : 'ESPACE_CANDIDAT'},
      expiresAt: expired ? 0 : 4102444800,
    ),
    accessToken: expired ? 'ancien' : 'nouveau',
    refreshToken: 'refresh',
  );
}
