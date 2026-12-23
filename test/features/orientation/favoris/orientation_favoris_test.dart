import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_middleware.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_state.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

import '../../../doubles/mocks.dart';
import '../../../doubles/orientation_fixtures.dart';
import '../../../dsl/app_state_dsl.dart';

void main() {
  late MockOrientationFavorisRepository repository;
  late List<dynamic> dispatched;

  final boulanger = mockPropositionMetier(id: "proposition-1", ordre: 1, codeRome: "D1102");
  final cuisinier = mockPropositionMetier(
    id: "proposition-2",
    ordre: 2,
    codeRome: "G1602",
    libelle: "Cuisinier / Cuisinière",
  );
  final jardinier = mockPropositionMetier(
    id: "proposition-3",
    ordre: 3,
    codeRome: "A1203",
    libelle: "Jardinier / Jardinière",
  );
  final favoris = [boulanger, cuisinier, jardinier];

  setUp(() {
    repository = MockOrientationFavorisRepository();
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
        OrientationFavorisMiddleware(repository).call,
      ],
    );
  }

  OrientationFavorisSuccessState favorisOf(Store<AppState> store) {
    return store.state.orientationFavorisState as OrientationFavorisSuccessState;
  }

  List<String> codesOf(Store<AppState> store) => favorisOf(store).metiers.map((metier) => metier.codeRome).toList();

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  void givenRetrait(String codeRome, Future<bool> Function() answer) {
    when(() => repository.retirer(any(), codeRome)).thenAnswer((_) => answer());
  }

  group("chargement", () {
    test("charge les favoris du compte connecté", () async {
      when(() => repository.get("id")).thenAnswer((_) async => favoris);
      final store = storeFrom(givenState().loggedInMiloUser());

      store.dispatch(OrientationFavorisRequestAction());
      expect(store.state.orientationFavorisState, isA<OrientationFavorisLoadingState>());
      await flush();

      expect(favorisOf(store).metiers, favoris);
      expect(favorisOf(store).dernierRetire, isNull);
    });

    test("une liste vide est un succès, pas une erreur", () async {
      when(() => repository.get(any())).thenAnswer((_) async => []);
      final store = storeFrom(givenState().loggedInMiloUser());

      store.dispatch(OrientationFavorisRequestAction());
      await flush();

      expect(favorisOf(store).metiers, isEmpty);
    });

    test("une erreur de l'API passe l'état en échec", () async {
      when(() => repository.get(any())).thenAnswer((_) async => null);
      final store = storeFrom(givenState().loggedInMiloUser());

      store.dispatch(OrientationFavorisRequestAction());
      await flush();

      expect(store.state.orientationFavorisState, isA<OrientationFavorisFailureState>());
    });

    test("après un échec, une nouvelle demande recharge", () async {
      when(() => repository.get(any())).thenAnswer((_) async => null);
      final store = storeFrom(givenState().loggedInMiloUser());
      store.dispatch(OrientationFavorisRequestAction());
      await flush();

      when(() => repository.get(any())).thenAnswer((_) async => favoris);
      store.dispatch(OrientationFavorisRequestAction());
      await flush();

      expect(favorisOf(store).metiers, favoris);
    });

    test("une demande pendant un chargement n'appelle pas l'API une seconde fois", () async {
      final response = Completer<List<PropositionMetier>?>();
      when(() => repository.get(any())).thenAnswer((_) => response.future);
      final store = storeFrom(givenState().loggedInMiloUser());

      store.dispatch(OrientationFavorisRequestAction());
      store.dispatch(OrientationFavorisRequestAction());
      response.complete(favoris);
      await flush();

      verify(() => repository.get(any())).called(1);
    });

    test("sans utilisateur connecté, échoue sans appeler l'API", () async {
      final store = storeFrom(givenState());

      store.dispatch(OrientationFavorisRequestAction());
      await flush();

      expect(store.state.orientationFavorisState, isA<OrientationFavorisFailureState>());
      verifyNever(() => repository.get(any()));
    });

    for (final (name, changeOfAccount) in [
      ("une déconnexion", () => RequestLogoutAction(LogoutReason.userLogout)),
      ("une reprise de compte invité", () => RepriseCompteInviteSuccessAction()),
    ]) {
      test("une réponse arrivée après $name n'écrit rien pour le nouveau compte", () async {
        final response = Completer<List<PropositionMetier>?>();
        when(() => repository.get(any())).thenAnswer((_) => response.future);
        final store = storeFrom(givenState().loggedInMiloUser());

        store.dispatch(OrientationFavorisRequestAction());
        store.dispatch(changeOfAccount());
        store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
        response.complete(favoris);
        await flush();

        expect(dispatched.whereType<OrientationFavorisSuccessAction>(), isEmpty);
        expect(store.state.orientationFavorisState, isA<OrientationFavorisNotInitializedState>());
      });

      test("une erreur arrivée après $name n'écrit rien pour le nouveau compte", () async {
        final response = Completer<List<PropositionMetier>?>();
        when(() => repository.get(any())).thenAnswer((_) => response.future);
        final store = storeFrom(givenState().loggedInMiloUser());

        store.dispatch(OrientationFavorisRequestAction());
        store.dispatch(changeOfAccount());
        store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
        response.complete(null);
        await flush();

        expect(dispatched.whereType<OrientationFavorisFailureAction>(), isEmpty);
        expect(store.state.orientationFavorisState, isA<OrientationFavorisNotInitializedState>());
      });

      test("$name remet les favoris à zéro", () {
        final store = storeFrom(givenState().loggedInMiloUser().withOrientationFavoris(favoris));

        store.dispatch(changeOfAccount());

        expect(store.state.orientationFavorisState, isA<OrientationFavorisNotInitializedState>());
      });
    }
  });

  group("retrait", () {
    final initial = givenState().loggedInMiloUser().withOrientationFavoris(favoris);

    test("le métier quitte la liste tout de suite et son libellé est gardé pour le bandeau", () async {
      final response = Completer<bool>();
      givenRetrait("G1602", () => response.future);
      final store = storeFrom(initial);

      store.dispatch(OrientationFavoriRetirerAction("G1602"));

      expect(favorisOf(store).metiers, [boulanger, jardinier]);
      expect(favorisOf(store).dernierRetire, "Cuisinier / Cuisinière");
      verify(() => repository.retirer("id", "G1602")).called(1);
      response.complete(true);
      await flush();
      expect(favorisOf(store).metiers, [boulanger, jardinier]);
      expect(favorisOf(store).dernierRetire, "Cuisinier / Cuisinière");
    });

    test("un second retrait remplace le libellé du bandeau", () async {
      givenRetrait("G1602", () async => true);
      givenRetrait("D1102", () async => true);
      final store = storeFrom(initial);

      store.dispatch(OrientationFavoriRetirerAction("G1602"));
      store.dispatch(OrientationFavoriRetirerAction("D1102"));
      await flush();

      expect(codesOf(store), ["A1203"]);
      expect(favorisOf(store).dernierRetire, "Boulanger / Boulangère");
    });

    test("fermer le bandeau efface le libellé et garde la liste", () async {
      givenRetrait("G1602", () async => true);
      final store = storeFrom(initial);
      store.dispatch(OrientationFavoriRetirerAction("G1602"));
      await flush();

      store.dispatch(OrientationFavoriBandeauFermeAction());

      expect(favorisOf(store).dernierRetire, isNull);
      expect(favorisOf(store).metiers, [boulanger, jardinier]);
    });

    test("retirer le dernier favori laisse une liste vide", () async {
      givenRetrait("D1102", () async => true);
      final store = storeFrom(givenState().loggedInMiloUser().withOrientationFavoris([boulanger]));

      store.dispatch(OrientationFavoriRetirerAction("D1102"));
      await flush();

      expect(favorisOf(store).metiers, isEmpty);
      expect(favorisOf(store).dernierRetire, "Boulanger / Boulangère");
    });

    for (final (name, codeRome, index) in [
      ("au milieu", "G1602", 1),
      ("en tête", "D1102", 0),
      ("en queue", "A1203", 2),
    ]) {
      test("retrait refusé $name : le métier revient à sa place, sans bandeau, avec une erreur à afficher", () async {
        givenRetrait(codeRome, () async => false);
        final store = storeFrom(initial);

        store.dispatch(OrientationFavoriRetirerAction(codeRome));
        expect(favorisOf(store).metiers, hasLength(2));
        await flush();

        expect(favorisOf(store).metiers, favoris);
        expect(favorisOf(store).dernierRetire, isNull);
        expect(favorisOf(store).dernierRetraitRefuse, favoris[index].libelle);
      });
    }

    test("retrait refusé du dernier favori : la liste n'est plus vide", () async {
      givenRetrait("D1102", () async => false);
      final store = storeFrom(givenState().loggedInMiloUser().withOrientationFavoris([boulanger]));

      store.dispatch(OrientationFavoriRetirerAction("D1102"));
      await flush();

      expect(favorisOf(store).metiers, [boulanger]);
    });

    test(
      "retrait refusé après le retrait d'un autre métier : il revient à sa place, le bandeau de l'autre reste",
      () async {
        final refused = Completer<bool>();
        givenRetrait("G1602", () => refused.future);
        givenRetrait("D1102", () async => true);
        final store = storeFrom(initial);

        store.dispatch(OrientationFavoriRetirerAction("G1602"));
        store.dispatch(OrientationFavoriRetirerAction("D1102"));
        refused.complete(false);
        await flush();

        expect(codesOf(store), ["G1602", "A1203"]);
        expect(favorisOf(store).dernierRetire, "Boulanger / Boulangère");
      },
    );

    test("un retrait refusé efface une erreur précédente au retrait suivant", () async {
      givenRetrait("G1602", () async => false);
      givenRetrait("D1102", () async => true);
      final store = storeFrom(initial);
      store.dispatch(OrientationFavoriRetirerAction("G1602"));
      await flush();

      store.dispatch(OrientationFavoriRetirerAction("D1102"));

      expect(favorisOf(store).dernierRetraitRefuse, isNull);
    });

    test("un métier absent de la liste n'appelle pas l'API", () async {
      final store = storeFrom(initial);

      store.dispatch(OrientationFavoriRetirerAction("X0000"));
      await flush();

      expect(favorisOf(store).metiers, favoris);
      expect(favorisOf(store).dernierRetire, isNull);
      verifyNever(() => repository.retirer(any(), any()));
    });

    test("sans favoris chargés, un retrait ne fait rien", () async {
      final store = storeFrom(givenState().loggedInMiloUser());

      store.dispatch(OrientationFavoriRetirerAction("D1102"));
      await flush();

      expect(store.state.orientationFavorisState, isA<OrientationFavorisNotInitializedState>());
      verifyNever(() => repository.retirer(any(), any()));
    });

    for (final (name, changeOfAccount) in [
      ("une déconnexion", () => RequestLogoutAction(LogoutReason.userLogout)),
      ("une reprise de compte invité", () => RepriseCompteInviteSuccessAction()),
    ]) {
      test("un retrait refusé après $name ne remet rien dans l'état du nouveau compte", () async {
        final response = Completer<bool>();
        givenRetrait("G1602", () => response.future);
        final store = storeFrom(initial);

        store.dispatch(OrientationFavoriRetirerAction("G1602"));
        store.dispatch(changeOfAccount());
        store.dispatch(LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!));
        store.dispatch(OrientationFavorisSuccessAction([boulanger]));
        response.complete(false);
        await flush();

        expect(dispatched.whereType<OrientationFavoriRetraitFailureAction>(), isEmpty);
        expect(favorisOf(store).metiers, [boulanger]);
        expect(favorisOf(store).dernierRetraitRefuse, isNull);
      });
    }
  });
}
