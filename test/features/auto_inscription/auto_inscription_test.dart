import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_actions.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_middleware.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_actions.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';
import 'package:redux/redux.dart';

import '../../doubles/fixtures.dart';
import '../../doubles/mocks.dart';
import '../../dsl/app_state_dsl.dart';
import '../../dsl/matchers.dart';
import '../../dsl/sut_redux.dart';

void main() {
  group('AutoInscription', () {
    final sut = StoreSut();
    final repository = MockAutoInscriptionRepository();

    group("when requesting", () {
      sut.whenDispatchingAction(() => AutoInscriptionRequestAction(eventId: "1"));

      test('should load then succeed when request succeeds', () {
        when(() => repository.inscrire(any(), any())).thenAnswer((_) async => AutoInscriptionSuccess());

        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.autoInscriptionRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceed()]);
      });

      test('should load then fail when request fails with nombre de places inssufisantes', () {
        when(() => repository.inscrire(any(), any()))
            .thenAnswer((_) async => AutoInscriptionNombrePlacesInsuffisantes());

        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.autoInscriptionRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFailWithPlacesInsuffisantes()]);
      });

      test('should load then fail when request fails with conseiller inactif', () {
        when(() => repository.inscrire(any(), any())).thenAnswer((_) async => AutoInscriptionConseillerInactif());

        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.autoInscriptionRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFailWithConseillerInactif()]);
      });

      test('should load then fail when request fails with generic error', () {
        when(() => repository.inscrire(any(), any())).thenAnswer((_) async => AutoInscriptionGenericError());

        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.autoInscriptionRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFailWithGenericError()]);
      });

      test('should load then fail when request fails with conflit horaire', () {
        when(() => repository.inscrire(any(), any()))
            .thenAnswer((_) async => AutoInscriptionConflitHoraire(sessionId: "1"));

        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.autoInscriptionRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFailWithConflitHoraire()]);
      });
    });

    group('réponses tardives', () {
      late Store<AppState> store;
      late Completer<AutoInscriptionResult> response;
      late List<dynamic> actions;

      setUp(() {
        actions = [];
        response = Completer<AutoInscriptionResult>();
        when(() => repository.inscrire(any(), any())).thenAnswer((_) => response.future);
        store = Store<AppState>(
          reducer,
          initialState: givenState().loggedInMiloUser(),
          middleware: [
            AutoInscriptionMiddleware(repository).call,
            (store, action, next) {
              actions.add(action);
              next(action);
            },
          ],
        );
        addTearDown(store.teardown);
        store.dispatch(AutoInscriptionRequestAction(eventId: '1'));
        expect(store.state.autoInscriptionState, isA<AutoInscriptionLoadingState>());
      });

      Future<void> completeConflict() async {
        response.complete(AutoInscriptionConflitHoraire(sessionId: '1'));
        await response.future;
      }

      test('ignore un conflit après fermeture de la fiche', () async {
        store.dispatch(AutoInscriptionResetAction());
        await completeConflict();
        expect(store.state.autoInscriptionState, isA<AutoInscriptionNotInitializedState>());
      });

      test('ignore un conflit après changement de compte', () async {
        store.dispatch(LoginSuccessAction(mockUser(id: 'B')));
        await completeConflict();
        expect(store.state.userId(), 'B');
        expect(store.state.autoInscriptionState, isA<AutoInscriptionNotInitializedState>());
      });

      test('ne rafraîchit pas la session du compte suivant après un succès tardif', () async {
        store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
        store.dispatch(LoginSuccessAction(mockUser(id: 'B')));
        response.complete(AutoInscriptionSuccess());
        await response.future;
        expect(store.state.autoInscriptionState, isA<AutoInscriptionNotInitializedState>());
        expect(actions.whereType<AutoInscriptionSuccessAction>(), isEmpty);
        expect(actions.whereType<SessionMiloDetailsRequestAction>(), isEmpty);
      });

      test('seule la dernière tentative pour la même session compte', () async {
        final retry = Completer<AutoInscriptionResult>();
        when(() => repository.inscrire(any(), any())).thenAnswer((_) => retry.future);
        store.dispatch(AutoInscriptionRequestAction(eventId: '1'));
        await completeConflict();
        expect(store.state.autoInscriptionState, isA<AutoInscriptionLoadingState>());
        retry.complete(AutoInscriptionSuccess());
        await retry.future;
        expect(store.state.autoInscriptionState, isA<AutoInscriptionSuccessState>());
        expect(actions.whereType<SessionMiloDetailsRequestAction>(), hasLength(1));
      });
    });

    group("when resetting", () {
      sut.whenDispatchingAction(() => AutoInscriptionResetAction());

      test('should forget the previous failure', () {
        sut.givenStore =
            givenState() //
                .loggedInUser()
                .copyWith(
                  autoInscriptionState: AutoInscriptionFailureState(
                    error: AutoInscriptionConflitHoraire(sessionId: "1"),
                  ),
                )
                .store();

        sut.thenExpectChangingStatesThroughOrder([
          StateIs<AutoInscriptionNotInitializedState>((state) => state.autoInscriptionState),
        ]);
      });
    });
  });
}

Matcher _shouldFailWithConflitHoraire() => StateIs<AutoInscriptionFailureState>(
  (state) => state.autoInscriptionState,
  (state) => expect(state.error, isA<AutoInscriptionConflitHoraire>()),
);

Matcher _shouldLoad() => StateIs<AutoInscriptionLoadingState>((state) => state.autoInscriptionState);

Matcher _shouldFailWithPlacesInsuffisantes() => StateIs<AutoInscriptionFailureState>(
  (state) => state.autoInscriptionState,
  (state) => expect(state.error, isA<AutoInscriptionNombrePlacesInsuffisantes>()),
);

Matcher _shouldFailWithConseillerInactif() => StateIs<AutoInscriptionFailureState>(
  (state) => state.autoInscriptionState,
  (state) => expect(state.error, isA<AutoInscriptionConseillerInactif>()),
);

Matcher _shouldFailWithGenericError() => StateIs<AutoInscriptionFailureState>(
  (state) => state.autoInscriptionState,
  (state) => expect(state.error, isA<AutoInscriptionGenericError>()),
);

Matcher _shouldSucceed() => StateIs<AutoInscriptionSuccessState>((state) => state.autoInscriptionState);
