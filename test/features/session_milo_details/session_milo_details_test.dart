import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_actions.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_middleware.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_state.dart';
import 'package:pass_emploi_app/models/session_milo_details.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_state_source.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_store_extension.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

import '../../doubles/fixtures.dart';
import '../../doubles/mocks.dart';
import '../../dsl/app_state_dsl.dart';
import '../../dsl/matchers.dart';
import '../../dsl/sut_redux.dart';

void main() {
  for (final switchAccount in [false, true]) {
    for (final failure in [false, true]) {
      test(
        'ignores late session details (account change: $switchAccount, failure: $failure)',
        () async {
          final repository = _PendingSessionRepository();
          final store = Store<AppState>(
            reducer,
            initialState: givenState().loggedInMiloUser(),
            middleware: [SessionMiloDetailsMiddleware(repository).call],
          );
          store.dispatch(SessionMiloDetailsRequestAction('A'));
          if (switchAccount) {
            store.dispatch(SessionMiloDetailsResetAction());
            store.dispatch(NotLoggedInAction());
            store.dispatch(LoginSuccessAction(mockUser(id: 'second')));
          }
          store.dispatch(SessionMiloDetailsRequestAction('B'));
          await Future<void>.delayed(Duration.zero);
          const source = RendezvousStateSource.sessionMiloDetails;
          expect(store.getRendezvous(source, 'B').id, 'B');

          repository.first.complete(
            failure ? null : mockSessionMiloDetails(id: 'A'),
          );
          await Future<void>.delayed(Duration.zero);
          if (switchAccount) expect(store.state.userId(), 'second');
          expect(store.getRendezvous(source, 'B').id, 'B');
        },
      );
    }
  }

  test('ignores a previous login even when the same account reconnects without a new details request', () async {
    final repository = _PendingSessionRepository();
    final store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser(),
      middleware: [SessionMiloDetailsMiddleware(repository).call],
    );
    store.dispatch(SessionMiloDetailsRequestAction('A'));
    final loading = store.state.sessionMiloDetailsState;
    store.dispatch(LoginSuccessAction(store.state.user()!));
    repository.first.complete(mockSessionMiloDetails(id: 'A'));
    await Future<void>.delayed(Duration.zero);
    expect(store.state.sessionMiloDetailsState, same(loading));
  });

  test('cannot read another session from the loaded details', () async {
    final store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser(),
      middleware: [SessionMiloDetailsMiddleware(_PendingSessionRepository()).call],
    );
    store.dispatch(SessionMiloDetailsRequestAction('B'));
    await Future<void>.delayed(Duration.zero);
    expect(
      () => store.getRendezvous(RendezvousStateSource.sessionMiloDetails, 'A'),
      throwsException,
    );
  });

  test('rejects a response for an unexpected session', () async {
    final store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser(),
      middleware: [
        SessionMiloDetailsMiddleware(
          MockSessionMiloRepository()..mockGetDetailsSuccess(),
        ).call,
      ],
    );
    store.dispatch(SessionMiloDetailsRequestAction('different'));
    await Future<void>.delayed(Duration.zero);
    expect(
      store.state.sessionMiloDetailsState,
      isA<SessionMiloDetailsFailureState>(),
    );
  });

  group('SessionMiloDetails', () {
    final sut = StoreSut();

    group("when requesting", () {
      sut.whenDispatchingAction(() => SessionMiloDetailsRequestAction("1"));

      test('should load then succeed when request succeed', () {
        sut.givenStore =
            givenState() //
                .loggedIn()
                .store((f) => {f.sessionMiloRepository = MockSessionMiloRepository()..mockGetDetailsSuccess()});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceed()]);
      });

      test('should load then fail when request fail', () {
        sut.givenStore =
            givenState() //
                .loggedIn()
                .store((f) => {f.sessionMiloRepository = MockSessionMiloRepository()..mockGetDetailsFailure()});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFail()]);
      });
    });
  });
}

Matcher _shouldLoad() => StateIs<SessionMiloDetailsLoadingState>((state) => state.sessionMiloDetailsState);

Matcher _shouldFail() => StateIs<SessionMiloDetailsFailureState>((state) => state.sessionMiloDetailsState);

Matcher _shouldSucceed() {
  return StateIs<SessionMiloDetailsSuccessState>(
    (state) => state.sessionMiloDetailsState,
    (state) {
      expect(state.details, mockSessionMiloDetails());
    },
  );
}

class _PendingSessionRepository extends MockSessionMiloRepository {
  final first = Completer<SessionMiloDetails?>();

  @override
  Future<SessionMiloDetails?> getDetails({
    required String userId,
    required String sessionId,
  }) async {
    if (sessionId == 'A') return first.future;
    return mockSessionMiloDetails(id: sessionId);
  }
}
