import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_middleware.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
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

  void givenDecision(String idProposition, DecisionProposition decision, Future<bool> Function() answer) {
    when(
      () => repository.decider(
        any(),
        idExploration: "exploration-1",
        idProposition: idProposition,
        decision: decision,
      ),
    ).thenAnswer((_) => answer());
  }

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  group("création d'une exploration", () {
    final sut = StoreSut();

    group("quand on demande les métiers", () {
      sut.whenDispatchingAction(() => OrientationExplorationRequestAction(["27", "14", "17"]));

      test("charge puis affiche les propositions dans leur ordre, à partir de la première", () {
        when(() => repository.creer(any(), codes)).thenAnswer((_) async => mockExplorationOrientation());
        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.orientationExplorationRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceedAt(0)]);
      });

      test("charge puis échoue quand l'API échoue", () {
        when(() => repository.creer(any(), codes)).thenAnswer((_) async => null);
        sut.givenStore =
            givenState() //
                .loggedInUser()
                .store((f) => {f.orientationExplorationRepository = repository});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFail()]);
      });
    });

    test("une réponse arrivée après un changement de compte n'écrit pas dans l'état du nouveau compte", () async {
      final response = Completer<ExplorationOrientation?>();
      when(() => repository.creer(any(), any())).thenAnswer((_) => response.future);
      final store = storeFrom(givenState().loggedInMiloUser());

      store.dispatch(OrientationExplorationRequestAction(codes));
      store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
      store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
      response.complete(mockExplorationOrientation());
      await flush();

      expect(store.state.orientationExplorationState, isA<OrientationExplorationNotInitializedState>());
    });

    test("sans utilisateur connecté, échoue sans appeler l'API", () async {
      final store = storeFrom(givenState());

      store.dispatch(OrientationExplorationRequestAction(codes));
      await flush();

      expect(store.state.orientationExplorationState, isA<OrientationExplorationFailureState>());
      verifyNever(() => repository.creer(any(), any()));
    });
  });

  group("décision", () {
    final initial = givenState().loggedInMiloUser().withOrientationExploration(mockExplorationOrientation());

    test("passe à la carte suivante sans attendre la réponse de l'API", () async {
      final response = Completer<bool>();
      givenDecision("proposition-1", DecisionProposition.aime, () => response.future);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));

      final state = store.state.orientationExplorationState as OrientationExplorationSuccessState;
      expect(state.indexCourant, 1);
      expect(state.propositionCourante?.id, "proposition-2");
      response.complete(true);
    });

    test("envoie la décision de la carte courante", () async {
      givenDecision("proposition-1", DecisionProposition.passe, () async => true);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.passe));
      await flush();

      verify(
        () => repository.decider(
          initial.userId()!,
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.passe,
        ),
      ).called(1);
    });

    test("une décision sur une autre carte que la courante (double tap) est ignorée", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => true);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();

      expect((store.state.orientationExplorationState as OrientationExplorationSuccessState).indexCourant, 1);
      verify(
        () => repository.decider(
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
        final result = !firstAttempt;
        firstAttempt = false;
        return result;
      });
      givenDecision("proposition-2", DecisionProposition.passe, () async => true);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationDecisionAction("proposition-2", DecisionProposition.passe));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      verifyInOrder([
        () => repository.decider(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
        () => repository.decider(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-1",
          decision: DecisionProposition.aime,
        ),
        () => repository.decider(
          any(),
          idExploration: "exploration-1",
          idProposition: "proposition-2",
          decision: DecisionProposition.passe,
        ),
      ]);
      expect(crashlytics.recorded, isEmpty);
    });

    test("après la dernière carte, l'exploration est terminée", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => true);
      final store = storeFrom(
        givenState().loggedInMiloUser().withOrientationExploration(mockExplorationOrientation(nombrePropositions: 1)),
      );

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));

      final state = store.state.orientationExplorationState as OrientationExplorationSuccessState;
      expect(state.isTerminee, isTrue);
      expect(state.propositionCourante, isNull);
    });
  });

  group("sortie de l'exploration", () {
    final initial = givenState().loggedInMiloUser().withOrientationExploration(mockExplorationOrientation());

    test("réinitialise l'état", () async {
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationExitAction());
      await flush();

      expect(store.state.orientationExplorationState, isA<OrientationExplorationNotInitializedState>());
    });

    test("une décision qui échoue encore à la sortie est signalée à Crashlytics", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => false);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      expect(crashlytics.recorded.single, isA<DecisionsOrientationNonEnvoyeesException>());
    });

    test("après une déconnexion, les décisions en attente ne sont plus envoyées", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => false);
      final store = storeFrom(initial);

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
      store.dispatch(OrientationExplorationExitAction());
      await flush();

      verify(
        () => repository.decider(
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
      expect(state.exploration, mockExplorationOrientation());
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
