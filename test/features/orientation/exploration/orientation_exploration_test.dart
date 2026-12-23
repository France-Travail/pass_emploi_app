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
  late List<dynamic> dispatched;
  final codes = ["27", "14", "17"];

  setUpAll(() => registerFallbackValue(DecisionProposition.aime));

  setUp(() {
    repository = MockOrientationExplorationRepository();
    crashlytics = _CrashlyticsSpy();
    dispatched = [];
  });

  Store<AppState> storeFrom(AppState state) {
    return Store<AppState>(
      reducer,
      initialState: state,
      middleware: [
        (store, action, next) {
          dispatched.add(action);
          next(action);
        },
        OrientationExplorationMiddleware(repository, crashlytics).call,
      ],
    );
  }

  void givenDecisionResponse(
    String idProposition,
    DecisionProposition decision,
    Future<DecisionResponse> Function() answer,
  ) {
    when(
      () => repository.decide(
        any(),
        idExploration: "exploration-1",
        idProposition: idProposition,
        decision: decision,
      ),
    ).thenAnswer((_) => answer());
  }

  void givenDecision(String idProposition, DecisionProposition decision, Future<DecisionDelivery> Function() answer) {
    givenDecisionResponse(idProposition, decision, () async => DecisionResponse(delivery: await answer()));
  }

  OrientationExplorationSuccessState explorationOf(Store<AppState> store) {
    return store.state.orientationExplorationState as OrientationExplorationSuccessState;
  }

  AppState initialOfThree() {
    return givenState().loggedInMiloUser().withOrientationExploration(mockOrientationExploration());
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

  group("résultat de la fin d'exploration", () {
    final lastCard = givenState().loggedInMiloUser().withOrientationExploration(
      mockOrientationExploration(nombrePropositions: 1),
    );
    final retenus = [
      mockPropositionMetier(id: "proposition-1", ordre: 1),
      mockPropositionMetier(id: "proposition-2", ordre: 2),
      mockPropositionMetier(id: "proposition-3", ordre: 3),
    ];

    void decideLastCard(Store<AppState> store) {
      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
    }

    test("la réponse de la dernière décision donne les métiers retenus", () async {
      givenDecisionResponse(
        "proposition-1",
        DecisionProposition.aime,
        () async => DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus),
      );
      final store = storeFrom(lastCard);

      decideLastCard(store);
      await flush();

      expect(explorationOf(store).metiersRetenus, retenus);
      expect(explorationOf(store).resultatEnEchec, isFalse);
      expect(dispatched.whereType<OrientationExplorationResultatAction>().single.metiers, retenus);
    });

    test("une réponse sans métiers retenus à une décision intermédiaire n'affiche rien", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.sent);
      final store = storeFrom(initialOfThree());

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();

      expect(explorationOf(store).metiersRetenus, isNull);
      expect(explorationOf(store).resultatEnEchec, isFalse);
    });

    test("un résultat renvoyé à une décision intermédiaire (démo) n'est pas affiché avant la fin", () async {
      givenDecisionResponse(
        "proposition-1",
        DecisionProposition.aime,
        () async => DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus),
      );
      final store = storeFrom(initialOfThree());

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();

      expect(explorationOf(store).metiersRetenus, isNull);
      expect(dispatched.whereType<OrientationExplorationResultatAction>(), isEmpty);
    });

    test("une décision intermédiaire en échec n'affiche aucun échec", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.toRetry);
      final store = storeFrom(initialOfThree());

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();

      expect(explorationOf(store).resultatEnEchec, isFalse);
      expect(dispatched.whereType<OrientationExplorationResultatFailureAction>(), isEmpty);
    });

    test("la dernière décision en échec affiche l'échec, puis le renvoi donne les métiers retenus", () async {
      var attempts = 0;
      givenDecisionResponse("proposition-1", DecisionProposition.aime, () async {
        attempts++;
        return attempts == 1
            ? DecisionResponse(delivery: DecisionDelivery.toRetry)
            : DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus);
      });
      final store = storeFrom(lastCard);

      decideLastCard(store);
      await flush();

      expect(explorationOf(store).resultatEnEchec, isTrue);
      expect(explorationOf(store).metiersRetenus, isNull);

      store.dispatch(OrientationExplorationResendAction());
      expect(explorationOf(store).resultatEnEchec, isFalse);
      await flush();

      expect(attempts, 2);
      expect(explorationOf(store).metiersRetenus, retenus);
      expect(explorationOf(store).resultatEnEchec, isFalse);
    });

    test("une décision intermédiaire rejouée avant les suivantes ne retarde pas les métiers retenus", () async {
      var firstAttempt = true;
      givenDecision("proposition-1", DecisionProposition.aime, () async {
        final result = firstAttempt ? DecisionDelivery.toRetry : DecisionDelivery.sent;
        firstAttempt = false;
        return result;
      });
      givenDecision("proposition-2", DecisionProposition.passe, () async => DecisionDelivery.sent);
      givenDecisionResponse(
        "proposition-3",
        DecisionProposition.aime,
        () async => DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus),
      );
      final store = storeFrom(initialOfThree());

      store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
      await flush();
      store.dispatch(OrientationExplorationDecisionAction("proposition-2", DecisionProposition.passe));
      await flush();
      expect(explorationOf(store).resultatEnEchec, isFalse);
      store.dispatch(OrientationExplorationDecisionAction("proposition-3", DecisionProposition.aime));
      await flush();

      expect(explorationOf(store).resultatEnEchec, isFalse);
      expect(explorationOf(store).metiersRetenus, retenus);
    });

    test("la dernière décision acceptée sans résultat lisible affiche l'échec, et le renvoi la rejoue", () async {
      var attempts = 0;
      givenDecisionResponse("proposition-1", DecisionProposition.aime, () async {
        attempts++;
        return attempts == 1
            ? DecisionResponse(delivery: DecisionDelivery.sent)
            : DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus);
      });
      final store = storeFrom(lastCard);

      decideLastCard(store);
      await flush();

      expect(explorationOf(store).resultatEnEchec, isTrue);

      store.dispatch(OrientationExplorationResendAction());
      await flush();

      expect(attempts, 2);
      expect(explorationOf(store).metiersRetenus, retenus);
      expect(explorationOf(store).resultatEnEchec, isFalse);
    });

    test("la dernière décision refusée par l'API affiche l'échec, et le renvoi la rejoue", () async {
      var attempts = 0;
      givenDecisionResponse("proposition-1", DecisionProposition.aime, () async {
        attempts++;
        return attempts == 1
            ? DecisionResponse(delivery: DecisionDelivery.rejected)
            : DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus);
      });
      final store = storeFrom(lastCard);

      decideLastCard(store);
      await flush();

      expect(explorationOf(store).resultatEnEchec, isTrue);

      store.dispatch(OrientationExplorationResendAction());
      await flush();

      expect(attempts, 2);
      expect(explorationOf(store).metiersRetenus, retenus);
    });

    test("un renvoi encore sans résultat affiche de nouveau l'échec", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.sent);
      final store = storeFrom(lastCard);

      decideLastCard(store);
      await flush();
      store.dispatch(OrientationExplorationResendAction());
      await flush();

      expect(explorationOf(store).resultatEnEchec, isTrue);
      expect(explorationOf(store).metiersRetenus, isNull);
    });

    for (final (name, changeOfAccount) in [
      ("une déconnexion", () => RequestLogoutAction(LogoutReason.userLogout)),
      ("une reprise de compte invité", () => RepriseCompteInviteSuccessAction()),
    ]) {
      test("une réponse arrivée après $name n'écrit rien pour le nouveau compte", () async {
        final response = Completer<DecisionResponse>();
        givenDecisionResponse("proposition-1", DecisionProposition.aime, () => response.future);
        final store = storeFrom(lastCard);

        decideLastCard(store);
        store.dispatch(changeOfAccount());
        store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
        store.dispatch(OrientationExplorationSuccessAction(mockOrientationExploration(nombrePropositions: 0)));
        response.complete(DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus));
        await flush();

        expect(dispatched.whereType<OrientationExplorationResultatAction>(), isEmpty);
        expect(dispatched.whereType<OrientationExplorationResultatFailureAction>(), isEmpty);
        expect(explorationOf(store).metiersRetenus, isNull);
      });

      test("la dernière décision n'est pas rejouée pour le nouveau compte après $name", () async {
        givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.sent);
        final store = storeFrom(lastCard);
        decideLastCard(store);
        await flush();
        expect(explorationOf(store).resultatEnEchec, isTrue);

        store.dispatch(changeOfAccount());
        store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
        store.dispatch(OrientationExplorationSuccessAction(mockOrientationExploration(nombrePropositions: 0)));
        store.dispatch(OrientationExplorationResendAction());
        await flush();

        verify(
          () => repository.decide(
            any(),
            idExploration: any(named: "idExploration"),
            idProposition: any(named: "idProposition"),
            decision: any(named: "decision"),
          ),
        ).called(1);
        expect(explorationOf(store).resultatEnEchec, isFalse);
      });
    }

    test("à la sortie de l'exploration, la dernière décision n'est pas rejouée dans la suivante", () async {
      givenDecision("proposition-1", DecisionProposition.aime, () async => DecisionDelivery.sent);
      final store = storeFrom(lastCard);
      decideLastCard(store);
      await flush();
      store.dispatch(OrientationExplorationExitAction());
      await flush();
      clearInteractions(repository);

      store.dispatch(OrientationExplorationSuccessAction(mockOrientationExploration(nombrePropositions: 0)));
      store.dispatch(OrientationExplorationResendAction());
      await flush();

      verifyNever(
        () => repository.decide(
          any(),
          idExploration: any(named: "idExploration"),
          idProposition: any(named: "idProposition"),
          decision: any(named: "decision"),
        ),
      );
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

    group("quand une autre exploration est lancée pendant l'envoi de la sortie", () {
      final retenus = [mockPropositionMetier(id: "proposition-1", ordre: 1)];

      void givenSecondExplorationDecision(Future<DecisionResponse> Function() answer) {
        when(
          () => repository.decide(
            any(),
            idExploration: "exploration-2",
            idProposition: "proposition-1",
            decision: DecisionProposition.aime,
          ),
        ).thenAnswer((_) => answer());
      }

      Future<Store<AppState>> exitWhileDecisionIsStuck(Completer<DecisionDelivery> stuckDecision) async {
        givenDecision("proposition-1", DecisionProposition.aime, () => stuckDecision.future);
        final store = storeFrom(initial);
        store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
        await flush();
        store.dispatch(OrientationExplorationExitAction());
        await flush();
        store.dispatch(
          OrientationExplorationSuccessAction(mockOrientationExploration(id: "exploration-2", nombrePropositions: 1)),
        );
        store.dispatch(OrientationExplorationDecisionAction("proposition-1", DecisionProposition.aime));
        return store;
      }

      test("ses décisions sont envoyées et son résultat arrive", () async {
        final stuckDecision = Completer<DecisionDelivery>();
        givenSecondExplorationDecision(
          () async => DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus),
        );
        final store = await exitWhileDecisionIsStuck(stuckDecision);

        stuckDecision.complete(DecisionDelivery.toRetry);
        await flush();

        expect(explorationOf(store).exploration.id, "exploration-2");
        expect(explorationOf(store).metiersRetenus, retenus);
        expect(explorationOf(store).resultatEnEchec, isFalse);
        expect(crashlytics.recorded.single, isA<UnsentOrientationDecisionsException>());
      });

      test("sa dernière décision peut être renvoyée après un échec", () async {
        final stuckDecision = Completer<DecisionDelivery>();
        var attempts = 0;
        givenSecondExplorationDecision(() async {
          attempts++;
          return attempts == 1
              ? const DecisionResponse(delivery: DecisionDelivery.toRetry)
              : DecisionResponse(delivery: DecisionDelivery.sent, metiersRetenus: retenus);
        });
        final store = await exitWhileDecisionIsStuck(stuckDecision);
        stuckDecision.complete(DecisionDelivery.toRetry);
        await flush();
        expect(explorationOf(store).resultatEnEchec, isTrue);

        store.dispatch(OrientationExplorationResendAction());
        await flush();

        expect(explorationOf(store).metiersRetenus, retenus);
        expect(explorationOf(store).resultatEnEchec, isFalse);
      });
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
