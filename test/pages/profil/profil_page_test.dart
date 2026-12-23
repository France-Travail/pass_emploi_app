import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/configuration/configuration_state.dart';
import 'package:pass_emploi_app/features/details_jeune/details_jeune_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_middleware.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_favoris_page.dart';
import 'package:pass_emploi_app/pages/profil/profil_page.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

import '../../doubles/fixtures.dart';
import '../../doubles/mocks.dart';
import '../../doubles/orientation_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  final boulanger = mockPropositionMetier(libelle: "Boulanger / Boulangère");
  final soigneur = mockPropositionMetier(
    id: "proposition-2",
    ordre: 2,
    codeRome: "A1501",
    libelle: "Soigneur animalier / Soigneuse animalière",
  );
  final jardinier = mockPropositionMetier(
    id: "proposition-3",
    ordre: 3,
    codeRome: "A1203",
    libelle: "Jardinier paysagiste / Jardinière paysagiste",
  );
  final favoris = [boulanger, soigneur, jardinier];
  const sousTitre = "Boulanger, soigneur animalier, jardinier paysagiste";

  late MockOrientationFavorisRepository repository;

  setUp(() {
    repository = MockOrientationFavorisRepository();
    when(() => repository.get(any())).thenAnswer((_) async => favoris);
  });

  AppState passEmploi(AppState state) {
    return state.copyWith(
      configurationState: ConfigurationState(configuration(brand: Brand.passEmploi)),
    );
  }

  Store<AppState> storeWithMiddleware(AppState state) {
    return Store<AppState>(
      reducer,
      initialState: state,
      middleware: [OrientationFavorisMiddleware(repository).call],
    );
  }

  Future<void> pumpPage(WidgetTester tester, Store<AppState> store) async {
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(home: ProfilPage()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  void useScreen(
    WidgetTester tester, {
    required Size size,
    double textScale = 1,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  double top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

  group("tuile Mes métiers favoris", () {
    testWidgets(
      "un jeune 1j1s la voit sous le titre de section, avant Mon compte",
      (tester) async {
        await pumpPage(
          tester,
          storeWithMiddleware(givenState().loggedInMiloUser()),
        );

        expect(
          find.text(Strings.orientationProfilSectionTitre),
          findsOneWidget,
        );
        expect(find.text(Strings.orientationFavorisTitre), findsOneWidget);
        expect(
          top(tester, Strings.orientationProfilSectionTitre),
          lessThan(top(tester, Strings.orientationFavorisTitre)),
        );
        expect(
          top(tester, Strings.orientationFavorisTitre),
          lessThan(top(tester, Strings.myAccountLabel)),
        );
      },
    );

    testWidgets("un invité 1j1s la voit avant Besoin d'aide", (tester) async {
      await pumpPage(
        tester,
        storeWithMiddleware(
          givenState().loggedInUser(loginMode: LoginMode.INVITE),
        ),
      );

      expect(find.text(Strings.myAccountLabel), findsNothing);
      expect(find.text(Strings.orientationFavorisTitre), findsOneWidget);
      expect(
        top(tester, Strings.orientationFavorisTitre),
        lessThan(top(tester, Strings.helpTitle)),
      );
    });

    testWidgets("elle charge les favoris à l'ouverture", (tester) async {
      await pumpPage(
        tester,
        storeWithMiddleware(givenState().loggedInMiloUser()),
      );

      verify(() => repository.get("id")).called(1);
    });

    testWidgets(
      "en pass emploi, elle est absente et les favoris ne sont pas demandés",
      (tester) async {
        final store = StoreSpy.withState(passEmploi(givenState().loggedInMiloUser()));

        await pumpPage(tester, store);

        expect(find.text(Strings.orientationFavorisTitre), findsNothing);
        expect(find.text(Strings.orientationProfilSectionTitre), findsNothing);
        expect(
          store.dispatchedActions.whereType<DetailsJeuneRequestAction>(),
          hasLength(1),
        );
        expect(
          store.dispatchedActions.whereType<OrientationFavorisRequestAction>(),
          isEmpty,
        );
      },
    );

    testWidgets("elle affiche le nom au masculin des favoris en sous-titre", (
      tester,
    ) async {
      await pumpPage(
        tester,
        storeWithMiddleware(givenState().loggedInMiloUser()),
      );

      expect(find.text(sousTitre), findsOneWidget);
    });

    testWidgets("sans favori, il n'y a pas de sous-titre", (tester) async {
      when(
        () => repository.get(any()),
      ).thenAnswer((_) async => <PropositionMetier>[]);

      await pumpPage(
        tester,
        storeWithMiddleware(givenState().loggedInMiloUser()),
      );

      expect(find.text(sousTitre), findsNothing);
      expect(find.text(Strings.orientationFavorisTitre), findsOneWidget);
    });

    testWidgets("en cas d'échec du chargement, il n'y a pas de sous-titre", (
      tester,
    ) async {
      when(() => repository.get(any())).thenAnswer((_) async => null);

      await pumpPage(
        tester,
        storeWithMiddleware(givenState().loggedInMiloUser()),
      );

      expect(find.text(sousTitre), findsNothing);
      expect(find.text(Strings.orientationFavorisTitre), findsOneWidget);
    });

    testWidgets("pendant le chargement, il n'y a pas de sous-titre", (
      tester,
    ) async {
      when(
        () => repository.get(any()),
      ).thenAnswer((_) => Completer<List<PropositionMetier>?>().future);

      await pumpPage(
        tester,
        storeWithMiddleware(givenState().loggedInMiloUser()),
      );

      expect(find.text(sousTitre), findsNothing);
      expect(find.text(Strings.orientationFavorisTitre), findsOneWidget);
    });

    testWidgets("le tap ouvre la page des favoris", (tester) async {
      await pumpPage(
        tester,
        storeWithMiddleware(givenState().loggedInMiloUser()),
      );

      await tester.tap(find.text(Strings.orientationFavorisTitre));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(OrientationFavorisPage), findsOneWidget);
    });

    testWidgets(
      "la tuile est un seul bouton dont le nom contient le titre et le sous-titre",
      (tester) async {
        final semantics = tester.ensureSemantics();

        await pumpPage(
          tester,
          storeWithMiddleware(givenState().loggedInMiloUser()),
        );

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              "${Strings.orientationFavorisTitre}. $sousTitre",
            ),
          ),
          isSemantics(
            label: "${Strings.orientationFavorisTitre}. $sousTitre",
            isButton: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      },
    );

    testWidgets("le titre de section est un titre de niveau 2", (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(
        tester,
        storeWithMiddleware(givenState().loggedInMiloUser()),
      );

      expect(
        tester.getSemantics(find.text(Strings.orientationProfilSectionTitre)).headingLevel,
        2,
      );
      semantics.dispose();
    });

    testWidgets(
      "à 200 % sur 320 dp, le sous-titre est affiché en entier sans débordement",
      (tester) async {
        useScreen(tester, size: const Size(320, 568), textScale: 2);

        await pumpPage(
          tester,
          storeWithMiddleware(givenState().loggedInMiloUser()),
        );

        expect(tester.takeException(), isNull);
        expect(tester.widget<Text>(find.text(sousTitre)).maxLines, isNull);
        expect(tester.renderObject<RenderParagraph>(find.text(sousTitre)).didExceedMaxLines, isFalse);
        await tester.ensureVisible(find.text(sousTitre));
        await tester.pump();
        expect(find.text(sousTitre).hitTestable(), findsOneWidget);
      },
    );

    testWidgets(
      "après un changement de compte, les favoris de l'ancien compte ne sont plus affichés",
      (tester) async {
        final store = storeWithMiddleware(givenState().loggedInMiloUser());
        await pumpPage(tester, store);
        expect(find.text(sousTitre), findsOneWidget);

        store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
        store.dispatch(
          LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(sousTitre), findsNothing);
      },
    );

    testWidgets(
      "une réponse de l'ancien compte arrivée après le changement de compte n'est pas affichée",
      (
        tester,
      ) async {
        final reponse = Completer<List<PropositionMetier>?>();
        when(() => repository.get(any())).thenAnswer((_) => reponse.future);
        final store = storeWithMiddleware(givenState().loggedInMiloUser());
        await pumpPage(tester, store);

        store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
        store.dispatch(
          LoginSuccessAction(givenState().loggedInPoleEmploiUser().user()!),
        );
        reponse.complete(favoris);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text(sousTitre), findsNothing);
      },
    );
  });
}
