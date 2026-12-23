import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/accueil/accueil_actions.dart';
import 'package:pass_emploi_app/features/accueil/accueil_middleware.dart';
import 'package:pass_emploi_app/features/accueil/accueil_state.dart';
import 'package:pass_emploi_app/features/alerte/create/alerte_create_actions.dart';
import 'package:pass_emploi_app/features/alerte/delete/alerte_delete_actions.dart';
import 'package:pass_emploi_app/features/auto_desinscription/auto_desinscription_actions.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_actions.dart';
import 'package:pass_emploi_app/features/demarche/create/create_demarche_actions.dart';
import 'package:pass_emploi_app/features/demarche/update/update_demarche_actions.dart';
import 'package:pass_emploi_app/features/favori/update/favori_update_actions.dart';
import 'package:pass_emploi_app/features/fonctionnalites/fonctionnalites_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/push_notification/register/register_push_notification_token_actions.dart';
import 'package:pass_emploi_app/features/suggestions_recherche/traiter/traiter_suggestion_recherche_actions.dart';
import 'package:pass_emploi_app/features/user_action/create/pending/user_action_create_pending_actions.dart';
import 'package:pass_emploi_app/features/user_action/create/user_action_create_actions.dart';
import 'package:pass_emploi_app/features/user_action/delete/user_action_delete_actions.dart';
import 'package:pass_emploi_app/features/user_action/update/user_action_update_actions.dart';
import 'package:pass_emploi_app/models/accueil/accueil.dart';
import 'package:pass_emploi_app/models/favori.dart';
import 'package:pass_emploi_app/models/fonctionnalite.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/accueil_repository.dart';
import 'package:redux/redux.dart';

import '../../doubles/dio_mock.dart';
import '../../doubles/fixtures.dart';
import '../../dsl/app_state_dsl.dart';
import '../../dsl/matchers.dart';
import '../../dsl/sut_redux.dart';

void main() {
  test(
    'silently refreshes a reminder on resume even when rights have not changed',
    () async {
      final initial = givenState().loggedInMiloUser().withPlanActionFonctionnalite().withAccueilMiloSuccess(
        Accueil(
          prochainRendezVous: mockRendezvous(id: 'A', date: DateTime(2100)),
        ),
      );
      final repository = _PendingAccueilRepository();
      final store = Store<AppState>(
        reducer,
        initialState: initial,
        middleware: [AccueilMiddleware(repository).call],
      );
      store.dispatch(ConfigureApplicationOnForegroundAction());
      store.dispatch(FonctionnalitesSuccessAction({Fonctionnalite.planAction}));
      expect(store.state.accueilState, same(initial.accueilState));
      final updated = Accueil(
        prochainRendezVous: mockRendezvous(id: 'B', date: DateTime(2100)),
      );
      repository.requests.single.complete(updated);
      await Future<void>.delayed(Duration.zero);
      expect(
        (store.state.accueilState as AccueilSuccessState).accueil,
        updated,
      );
      expect(store.state.campagneState, same(initial.campagneState));
    },
  );

  test(
    'a failed refresh keeps the previous reminder and ignores older responses',
    () async {
      final initial = givenState().loggedInMiloUser().withPlanActionFonctionnalite().withAccueilMiloSuccess(
        Accueil(
          prochainRendezVous: mockRendezvous(id: 'A', date: DateTime(2100)),
        ),
      );
      final repository = _PendingAccueilRepository();
      final store = Store<AppState>(
        reducer,
        initialState: initial,
        middleware: [AccueilMiddleware(repository).call],
      );
      store.dispatch(ConfigureApplicationOnForegroundAction());
      store.dispatch(ConfigureApplicationOnForegroundAction());
      repository.requests.last.complete(null);
      await Future<void>.delayed(Duration.zero);
      expect(store.state.accueilState, same(initial.accueilState));
      repository.requests.first.complete(mockAccueilMilo());
      await Future<void>.delayed(Duration.zero);
      expect(store.state.accueilState, same(initial.accueilState));
    },
  );

  test('resume does not refresh the standard home without a plan', () {
    final repository = _PendingAccueilRepository();
    final initial = givenState().loggedInMiloUser().withAccueilMiloSuccess(
      mockAccueilMilo(),
    );
    final store = Store<AppState>(
      reducer,
      initialState: initial,
      middleware: [AccueilMiddleware(repository).call],
    );
    store.dispatch(ConfigureApplicationOnForegroundAction());
    expect(repository.requests, isEmpty);
  });

  test('refreshes the reminder when the plan becomes available on an existing home', () async {
    final repository = AccueilRepositorySuccessStub();
    final store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser(),
      middleware: [AccueilMiddleware(repository).call],
    );
    store.dispatch(FonctionnalitesSuccessAction({Fonctionnalite.planAction}));
    await Future<void>.delayed(Duration.zero);
    expect(store.state.accueilState, isA<AccueilSuccessState>());
    expect(repository.cacheBypassed, isTrue);
  });

  for (final action in [AutoDesinscriptionSuccessAction(true), AutoInscriptionSuccessAction()]) {
    test('refreshes the reminder after ${action.runtimeType} without using the shared cache', () async {
      final initial = givenState().loggedInMiloUser().withPlanActionFonctionnalite().withAccueilMiloSuccess(
        Accueil(prochaineSessionMilo: mockSessionMilo(id: 'ancienne')),
      );
      final repository = AccueilRepositorySuccessStub();
      final store = Store<AppState>(reducer, initialState: initial, middleware: [AccueilMiddleware(repository).call]);
      store.dispatch(action);
      await Future<void>.delayed(Duration.zero);
      expect((store.state.accueilState as AccueilSuccessState).accueil, mockAccueilMilo());
      expect(repository.cacheBypassed, isTrue);
      expect(store.state.campagneState, same(initial.campagneState));
    });
  }

  test('a late response cannot restore a session after unsubscription', () async {
    final repository = _PendingAccueilRepository();
    final store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser().withPlanActionFonctionnalite(),
      middleware: [AccueilMiddleware(repository).call],
    );
    store.dispatch(AccueilRappelRequestAction());
    store.dispatch(AutoDesinscriptionSuccessAction(true));
    final updated = Accueil(prochainRendezVous: mockRendezvous(date: DateTime(2100)));
    repository.requests.last.complete(updated);
    await Future<void>.delayed(Duration.zero);
    repository.requests.first.complete(Accueil(prochaineSessionMilo: mockSessionMilo()));
    await Future<void>.delayed(Duration.zero);
    expect((store.state.accueilState as AccueilSuccessState).accueil, updated);
  });

  for (final switchAccount in [false, true]) {
    test('loads reminder only for the original account (switch: $switchAccount)', () async {
      final store = Store<AppState>(
        reducer,
        initialState: givenState().loggedInMiloUser().withPlanActionFonctionnalite(),
        middleware: [AccueilMiddleware(AccueilRepositorySuccessStub()).call],
      );
      final campagne = store.state.campagneState;
      store.dispatch(AccueilRappelRequestAction());
      if (switchAccount) {
        store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
        store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
      }
      await Future<void>.delayed(Duration.zero);
      if (switchAccount) {
        expect(store.state.accueilState, isA<AccueilNotInitializedState>());
      } else {
        expect(store.state.accueilState, isA<AccueilSuccessState>());
        expect(store.state.campagneState, same(campagne));
      }
    });
  }

  group('Accueil', () {
    final sut = StoreSut();

    group("when requesting", () {
      sut.whenDispatchingAction(() => AccueilRequestAction());

      test('should load then succeed when request succeed for milo', () {
        sut.givenStore =
            givenState() //
                .loggedInMiloUser()
                .store((f) => {f.accueilRepository = AccueilRepositorySuccessStub()});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceedMilo()]);
      });

      test('should load then fail when request fail for milo', () {
        sut.givenStore =
            givenState() //
                .loggedInMiloUser()
                .store((f) => {f.accueilRepository = AccueilRepositoryErrorStub()});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFail()]);
      });

      test('should load then succeed when request succeed for PoleEmploi', () {
        sut.givenStore =
            givenState() //
                .loggedInPoleEmploiUser()
                .store((f) => {f.accueilRepository = AccueilRepositorySuccessStub()});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceedPoleEmploi()]);
      });

      test('should load then fail when request fail for PoleEmploi', () {
        sut.givenStore =
            givenState() //
                .loggedInPoleEmploiUser()
                .store((f) => {f.accueilRepository = AccueilRepositoryErrorStub()});

        sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldFail()]);
      });

      test('should not fetch when user is invite', () {
        sut.givenStore =
            givenState() //
                .loggedInUser(loginMode: LoginMode.INVITE)
                .store((f) => {f.accueilRepository = AccueilRepositorySuccessStub()});

        sut.thenExpectNever(_shouldLoad());
      });
    });

    group("when a user change occurs", () {
      void expectLoadingWhen(dynamic action) {
        sut.whenDispatchingAction(() => action);

        test('should load then succeed when request succeed for milo', () {
          sut.givenStore =
              givenState() //
                  .loggedIn()
                  .store((f) => {f.accueilRepository = AccueilRepositorySuccessStub()});

          sut.thenExpectChangingStatesThroughOrder([_shouldLoad()]);
        });
      }

      expectLoadingWhen(UserActionCreateSuccessAction("id"));
      expectLoadingWhen(UserActionDeleteSuccessAction("id"));
      expectLoadingWhen(UserActionUpdateSuccessAction(actionId: "id", request: mockUserActionUpdateRequest()));
      expectLoadingWhen(CreateDemarcheSuccessAction("id"));
      expectLoadingWhen(UpdateDemarcheSuccessAction(mockDemarche()));
      expectLoadingWhen(FavoriUpdateSuccessAction("id", FavoriStatus.removed, null));
      expectLoadingWhen(AlerteCreateSuccessAction(mockOffreEmploiAlerte()));
      expectLoadingWhen(AlerteDeleteSuccessAction("id"));
      expectLoadingWhen(AccepterSuggestionRechercheSuccessAction("id", mockOffreEmploiAlerte()));
      expectLoadingWhen(RefuserSuggestionRechercheSuccessAction("id"));
    });

    group("when pending user actions have been created", () {
      sut.whenDispatchingAction(() => UserActionCreatePendingAction(0));

      group("and request succeeds", () {
        test("should display loading and success", () {
          sut.givenStore = givenState()
              .loggedIn() //
              .withPendingUserActions(1)
              .store((f) => {f.accueilRepository = AccueilRepositorySuccessStub()});
          sut.thenExpectChangingStatesThroughOrder([_shouldLoad(), _shouldSucceedMilo()]);
        });
      });
    });
  });
}

Matcher _shouldLoad() => StateIs<AccueilLoadingState>((state) => state.accueilState);

Matcher _shouldFail() => StateIs<AccueilFailureState>((state) => state.accueilState);

Matcher _shouldSucceedMilo() {
  return StateIs<AccueilSuccessState>(
    (state) => state.accueilState,
    (state) {
      expect(state.accueil, mockAccueilMilo());
    },
  );
}

Matcher _shouldSucceedPoleEmploi() {
  return StateIs<AccueilSuccessState>(
    (state) => state.accueilState,
    (state) {
      expect(state.accueil, mockAccueilPoleEmploi());
    },
  );
}

class AccueilRepositorySuccessStub extends AccueilRepository {
  bool cacheBypassed = false;
  AccueilRepositorySuccessStub() : super(DioMock());

  @override
  Future<Accueil?> getAccueilMissionLocale(String userId, DateTime maintenant, {bool bypassCache = false}) async {
    cacheBypassed = bypassCache;
    return mockAccueilMilo();
  }

  @override
  Future<Accueil?> getAccueilPoleEmploi(String userId, DateTime maintenant, {bool bypassCache = false}) async {
    return mockAccueilPoleEmploi();
  }
}

class AccueilRepositoryErrorStub extends AccueilRepository {
  AccueilRepositoryErrorStub() : super(DioMock());

  @override
  Future<Accueil?> getAccueilMissionLocale(String userId, DateTime maintenant, {bool bypassCache = false}) async {
    return null;
  }

  @override
  Future<Accueil?> getAccueilPoleEmploi(String userId, DateTime maintenant, {bool bypassCache = false}) async {
    return null;
  }
}

class _PendingAccueilRepository extends AccueilRepository {
  _PendingAccueilRepository() : super(DioMock());
  final requests = <Completer<Accueil?>>[];

  @override
  Future<Accueil?> getAccueilMissionLocale(String userId, DateTime maintenant, {bool bypassCache = false}) {
    final request = Completer<Accueil?>();
    requests.add(request);
    return request.future;
  }
}
