import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_middleware.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_exploration_repository.dart';
import 'package:redux/redux.dart';

import '../../../doubles/dummies.dart';
import '../../../doubles/mocks.dart';
import '../../../doubles/orientation_fixtures.dart';
import '../../../dsl/app_state_dsl.dart';
import '../../../dsl/matchers.dart';
import '../../../dsl/sut_redux.dart';

void main() {
  late MockOrientationExplorationRepository repository;
  late _CrashlyticsSpy crashlytics;
  final codes = ["27", "14", "17"];

  setUpAll(() => registerFallbackValue(DecisionProposition.aime));

  setUp(() {
    repository = MockOrientationExplorationRepository();
    crashlytics = _CrashlyticsSpy();
  });

  Store<AppState> storeFrom(AppState state) {
    return Store<AppState>(
      reducer,
      initialState: state,
      middleware: [OrientationExplorationMiddleware(repository, crashlytics).call],
    );
  }

  void givenDecision(String idProposition, DecisionProposition decision, Future<DecisionDelivery> Function() answer) {
    when(
      () => repository.decide(
        any(),
        idExploration: "exploration-1",
        idProposition: idProposition,
        decision: decision,
      ),
    ).thenAnswer((_) async => DecisionResponse(delivery: await answer()));
  }

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  group("création d'une exploration", () {
    final sut = StoreSut();

    group("quand on demande les métiers", () {
      sut.whenDispatchingAction(() => OrientationExplorationRequestAction(["27", "14", "17"]));

      test("charge puis affiche les propositions dans leur ordre, à partir de la première", () {
        when(() => repository.create(any(), codes)).thenAnswer((_) async => mockOrientationExploration());
        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.orientationExplorationRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceedAt(0)]);
      });

      test("charge puis échoue quand l'API échoue", () {
        when(() => repository.create(any(), codes)).thenAnswer((_) async => null);
        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.orientationExplorationRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFail()]);
      });
    });

    test("une réponse arrivée après un changement de compte n'écrit pas dans l'état du nouveau compte", () async {
      final response = Completer<OrientationExploration?>();
      when(() => repository.create(any(), any())).thenAnswer((_) => response.future);
      final store = storeFrom(givenState().loggedInMiloUser());

      store.dispatch(OrientationExplorationRequestAction(codes));
      store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
      store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
      response.complete(mockOrientationExploration());
      await flush();

      expect(store.state.orientationExplorationState, isA<OrientationExplorationNotInitializedState>());
    });

    test("sans utilisateur connecté, échoue sans appeler l'API", () async {
      final store = storeFrom(givenState());

      store.dispatch(OrientationExplorationRequestAction(codes));
      await flush();

      expect(store.state.orientationExplorationState, isA<OrientationExplorationFailureState>());
      verifyNever(() => repository.create(any(), any()));
    });
  });

  group("décision", () {
    final initial = givenState().loggedInMiloUser().withOrientationExploration(mockOrientationExploration());

    test("passe à la carte suivante sans attendre la réponse de l'API", () async {
      final response = Completer<DecisionDelivery>();
      givenDecision("proposition-1", DecisionProposition.aime, () => response.future);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));

      final state = store.state.orientationExplorationState as OrientationExplorationSuccessState;
      expect(state.indexCourant, 1);
      expect(state.propositionCourante?.id, "proposition-2");
      response.complete(DecisionDelivery.sent);
    });

    test("envoie la décision de la carte courante", () async {
      givenDecision("proposition-1", DecisionProposition.passe, () async => DecisionDelivery.sent);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.passe));
      await flush();

      verify(
        () => repository.decide(
          initial.userId()!,
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.passe,
        ),
      ).called(1);
    });

    test("une décision sur une autre carte que la courante (double tap) est ignorée", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.sent);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();

      expect((store.state.orientationExplorationState as OrientationExplorationSuccessState).indexCourant, 1);
      verify(
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
      ).called(1);
    });

    test("une décision en échec est rejouée avant la suivante, puis n'est plus renvoyée", () async {
      var firstAttempt = true;
      givenDecision("proposition-1", DecisionProposition.aime, () async {
        final result = firstAttempt ? DecisionDelivery.toRetry : DecisionDelivery.sent;
        firstAttempt = false;
        return result;
      });
      givenDecision("proposition-2", DecisionProposition.passe, () async => DecisionDelivery.sent);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationDecisionAction("proposition-2", DecisionProposition.passe));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      verifyInOrder([
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-2",
          decision: DecisionProposition.passe,
        ),
      ]);
      expect(crashlytics.recorded, isEmpty);
    });

    test("une décision refusée par l'API sort de la file et ne bloque pas les suivantes", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.rejected);
      givenDecision("proposition-2", DecisionProposition.passe, () async => DecisionDelivery.sent);
      givenDecision("proposition-3", DecisionProposition.aime, () async => DecisionDelivery.sent);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationDecisionAction("proposition-2", DecisionProposition.passe));
      await flush();
      store.dispatch(OrientationExplorationDecisionAction("proposition-3", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      verify(
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: any(named: "decision"),
        ),
      ).called(1);
      verify(
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-2",
          decision: DecisionProposition.passe,
        ),
      ).called(1);
      verify(
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-3",
          decision: DecisionProposition.aime,
        ),
      ).called(1);
      expect(crashlytics.recorded, isEmpty);
    });

    test("après la dernière carte, l'exploration est terminée", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.sent);
      final store = storeFrom(
        givenState().loggedInMiloUser().withOrientationExploration(mockOrientationExploration(nombrePropositions: 1)),
      );

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));

      final state = store.state.orientationExplorationState as OrientationExplorationSuccessState;
      expect(state.isTerminee, isTrue);
      expect(state.propositionCourante, isNull);
    });
  });

  group("sortie de l'exploration", () {
    final initial = givenState().loggedInMiloUser().withOrientationExploration(mockOrientationExploration());

    test("réinitialise l'état", () async {
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationExitAction());
      await flush();

      expect(store.state.orientationExplorationState, isA<OrientationExplorationNotInitializedState>());
    });

    test("une décision qui échoue encore à la sortie est signalée à Crashlytics", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.toRetry);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      expect(crashlytics.recorded.single, isA<UnsentOrientationDecisionsException>());
    });

    test("une décision non envoyée à la sortie n'est pas comptée deux fois, et n'est pas rejouée dans l'exploration suivante", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.toRetry);
      final store = storeFrom(initial);
      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();
      expect(crashlytics.recorded, hasLength(1));
      clearInteractions(repository);

      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.sent);
      store.dispatch(OrientationExplorationSuccessAction(mockOrientationExploration()));
      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      expect(crashlytics.recorded, hasLength(1));
      verify(
        () => repository.decide(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
      ).called(1);
    });

    test("une décision en échec avant la sortie est envoyée au rejeu de sortie, sans rien signaler", () async {
      var attempts = 0;
      givenDecision("proposition-1", DecisionProposition.aime, () async {
        attempts++;
        return attempts == 1 ? DecisionDelivery.toRetry : DecisionDelivery.sent;
      });
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      expect(attempts, 2);
      expect(crashlytics.recorded, isEmpty);
    });

    test("après une reprise de compte invité, les décisions en attente ne sont plus envoyées", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.toRetry);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(RepriseCompteInviteSuccessAction());
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      verify(
        () => repository.decide(
          any(),
          idExploration: any(named: "idExploration"),
          idProposition: any(named: "idProposition"),
          decision: DecisionProposition.aime,
        ),
      ).called(1);
      expect(crashlytics.recorded, isEmpty);
    });

    test("après une déconnexion, les décisions en attente ne sont plus envoyées", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.toRetry);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      verify(
        () => repository.decide(
          any(),
          idExploration: any(named: "idExploration"),
          idProposition: any(named: "idProposition"),
          decision: DecisionProposition.aime,
        ),
      ).called(1);
      expect(crashlytics.recorded, isEmpty);
    });
  });
}

Matcher _shouldLoad() => StateIs<OrientationExplorationLoadingState>((state) => state.orientationExplorationState);

Matcher _shouldFail() => StateIs<OrientationExplorationFailureState>((state) => state.orientationExplorationState);

Matcher _shouldSucceedAt(int indexCourant) {
  return StateIs<OrientationExplorationSuccessState>(
    (state) => state.orientationExplorationState,
    (state) {
      expect(state.exploration, mockOrientationExploration());
      expect(state.indexCourant, indexCourant);
    },
  );
}

class _CrashlyticsSpy extends DummyCrashlytics {
  final List<dynamic> recorded = [];

  @override
  void recordNonNetworkException(dynamic exception, [StackTrace? stack, Uri? failingEndpoint]) =>
      recorded.add(exception);
}
