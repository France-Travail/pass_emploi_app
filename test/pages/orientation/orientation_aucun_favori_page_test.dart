import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_aucun_favori_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/store_extensions.dart';
import 'package:redux/redux.dart';

import '../../dsl/app_state_dsl.dart';

void main() {
  late Store<AppState> store;
  late List<Map<dynamic, dynamic>> accessibilityMessages;

  setUp(() => accessibilityMessages = []);

  void listenToAccessibility(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
      message,
    ) async {
      if (message is Map) accessibilityMessages.add(message);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(SystemChannels.accessibility, null),
    );
  }

  void useScreen(WidgetTester tester, {required Size size, double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    AppState? state,
    Brightness brightness = Brightness.light,
  }) async {
    store = Store<AppState>(reducer, initialState: state ?? givenState().loggedInUser());
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const OrientationAucunFavoriPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  AppState inviteState() => givenState().loggedInUser(loginMode: LoginMode.INVITE);

  AppState demandeurEmploiFranceTravailState() =>
      givenState().loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftDemandeurDEmploi);

  group("contenu", () {
    testWidgets("le titre est un titre de niveau 1 qui reçoit le focus, le message un titre de niveau 2", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);

      await pumpPage(tester);

      expect(tester.getSemantics(find.text("Les métiers pour toi")).headingLevel, 1);
      expect(tester.getSemantics(find.text("Aucun métier en favori pour l'instant")).headingLevel, 2);
      expect(accessibilityMessages.where((message) => message["type"] == "focus"), hasLength(1));
      semantics.dispose();
    });

    testWidgets("les textes et les deux boutons de la maquette pour un jeune accompagné", (tester) async {
      await pumpPage(tester);

      expect(find.text("Aucun métier en favori pour l'instant"), findsOneWidget);
      expect(
        find.text("Ça arrive. Choisis d'autres centres d'intérêt pour découvrir d'autres métiers."),
        findsOneWidget,
      );
      expect(find.text("Ton conseiller peut aussi t'aider à y voir plus clair."), findsOneWidget);
      expect(find.text("Revoir mes centres d'intérêt"), findsOneWidget);
      expect(find.text("En parler avec mon conseiller"), findsOneWidget);
    });

    testWidgets("l'illustration est décorative", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      final image = tester.widget<Image>(find.byType(Image));

      expect((image.image as AssetImage).assetName, Drawables.illustrationRechercheEmpty);
      expect(image.excludeFromSemantics, isTrue);
      semantics.dispose();
    });
  });

  group("conseiller", () {
    for (final (description, state) in [
      ("un invité", inviteState()),
      ("un demandeur d'emploi France Travail", demandeurEmploiFranceTravailState()),
    ]) {
      testWidgets("pour $description, ni le bouton ni la phrase sur le conseiller", (tester) async {
        await pumpPage(tester, state: state);

        expect(find.text("En parler avec mon conseiller"), findsNothing);
        expect(find.text("Ton conseiller peut aussi t'aider à y voir plus clair."), findsNothing);
        expect(find.text("Revoir mes centres d'intérêt"), findsOneWidget);
      });
    }

    testWidgets("« En parler avec mon conseiller » préremplit la messagerie et l'ouvre", (tester) async {
      await pumpPage(tester);

      await tester.ensureVisible(find.text("En parler avec mon conseiller"));
      await tester.tap(find.text("En parler avec mon conseiller"));
      await tester.pump();

      expect(store.state.chatBrouillonState.brouillon, Strings.orientationMessageConseillerAucunFavori);
      expect(store.getDeepLinkAs<NouveauMessageDeepLink>(), isNotNull);
    });

    testWidgets("un brouillon déjà écrit n'est pas remplacé", (tester) async {
      await pumpPage(tester, state: givenState().loggedInUser().chatBrouillon("Un message en cours"));

      await tester.ensureVisible(find.text("En parler avec mon conseiller"));
      await tester.tap(find.text("En parler avec mon conseiller"));
      await tester.pump();

      expect(store.state.chatBrouillonState.brouillon, "Un message en cours");
      expect(store.getDeepLinkAs<NouveauMessageDeepLink>(), isNotNull);
    });
  });

  testWidgets("« Revoir mes centres d'intérêt » ouvre les questions", (tester) async {
    await pumpPage(tester);

    await tester.ensureVisible(find.text("Revoir mes centres d'intérêt"));
    await tester.tap(find.text("Revoir mes centres d'intérêt"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OrientationQuestionsPage), findsOneWidget);
  });

  group("texte agrandi et petit écran", () {
    for (final brightness in Brightness.values) {
      testWidgets(
        "pas de débordement à 200 % sur un écran de 320 dp, tout s'atteint en défilant, thème ${brightness.name}",
        (
          tester,
        ) async {
          useScreen(tester, size: const Size(320, 568), textScale: 2);

          await pumpPage(tester, brightness: brightness);

          expect(tester.takeException(), isNull);
          for (final texte in [
            "Ton conseiller peut aussi t'aider à y voir plus clair.",
            "Revoir mes centres d'intérêt",
            "En parler avec mon conseiller",
          ]) {
            await tester.ensureVisible(find.text(texte));
            await tester.pump();
            expect(find.text(texte).hitTestable(), findsOneWidget, reason: texte);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
