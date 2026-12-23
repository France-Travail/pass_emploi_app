import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_middleware.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_aucun_favori_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_favoris_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_tile.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/buttons/tertiary_icon_button.dart';
import 'package:redux/redux.dart';

import '../../doubles/mocks.dart';
import '../../doubles/orientation_fixtures.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  late MockOrientationFavorisRepository repository;
  late Store<AppState> store;
  late List<Map<dynamic, dynamic>> accessibilityMessages;
  late _NavigationSpy navigation;

  final boulanger = mockPropositionMetier(
    id: "proposition-1",
    ordre: 1,
    codeRome: "D1102",
    libelle: "Boulanger / Boulangère",
    raisons: const [RaisonProposition(codeCentreInteret: "27", libelle: "Tu aimes cuisiner")],
  );
  final soigneur = mockPropositionMetier(
    id: "proposition-2",
    ordre: 2,
    codeRome: "A1501",
    libelle: "Soigneur animalier / Soigneuse animalière",
    raisons: const [RaisonProposition(codeCentreInteret: "17", libelle: "Tu aimes t'occuper d'animaux")],
  );
  final jardinier = mockPropositionMetier(
    id: "proposition-3",
    ordre: 3,
    codeRome: "A1203",
    libelle: "Jardinier paysagiste / Jardinière paysagiste",
    raisons: const [RaisonProposition(codeCentreInteret: "9", libelle: "Tu aimes être dans la nature")],
  );
  final favoris = [boulanger, soigneur, jardinier];

  setUp(() {
    repository = MockOrientationFavorisRepository();
    accessibilityMessages = [];
    navigation = _NavigationSpy();
    when(() => repository.get(any())).thenAnswer((_) async => favoris);
    when(() => repository.retirer(any(), any())).thenAnswer((_) async => true);
  });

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

  List<String> announcements() => [
    for (final message in accessibilityMessages)
      if (message["type"] == "announce") (message["data"] as Map)["message"] as String,
  ];

  List<dynamic> focusedNodes() => [
    for (final message in accessibilityMessages)
      if (message["type"] == "focus") message["nodeId"],
  ];

  void useScreen(WidgetTester tester, {required Size size, double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> pumpPage(WidgetTester tester, {Brightness brightness = Brightness.light}) async {
    store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser(),
      middleware: [OrientationFavorisMiddleware(repository).call],
    );
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          theme: ThemeData(brightness: brightness),
          navigatorObservers: [navigation],
          home: const OrientationFavorisPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  Finder retirer(String libelle) => find.descendant(
    of: find.ancestor(of: find.text(libelle), matching: find.byType(OrientationMetierTile)),
    matching: find.byType(TertiaryIconButton),
  );

  int nodeIdOf(WidgetTester tester, String label) => tester.getSemantics(find.bySemanticsLabel(label)).id;

  Future<void> retirerMetier(WidgetTester tester, String libelle) async {
    await tester.ensureVisible(retirer(libelle));
    await tester.tap(retirer(libelle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  group("ouverture", () {
    testWidgets("charge les favoris et les affiche dans l'ordre, avec leur raison", (tester) async {
      await pumpPage(tester);

      verify(() => repository.get("id")).called(1);
      expect(find.text("Mes métiers favoris"), findsOneWidget);
      expect(find.byType(OrientationMetierTile), findsNWidgets(3));
      expect(
        tester.getTopLeft(find.text("Boulanger / Boulangère")).dy,
        lessThan(tester.getTopLeft(find.text("Soigneur animalier / Soigneuse animalière")).dy),
      );
      expect(find.text("Tu aimes cuisiner"), findsOneWidget);
      expect(find.text("Tu aimes t'occuper d'animaux"), findsOneWidget);
      expect(find.text("Tu aimes être dans la nature"), findsOneWidget);
      expect(find.text("🍳"), findsOneWidget);
      expect(find.text("🐶"), findsOneWidget);
      expect(find.text("🌳"), findsOneWidget);
    });

    testWidgets("chaque ligne a un cœur plein et pas de chevron", (tester) async {
      await pumpPage(tester);

      expect(find.byIcon(DsfrIcons.healthHeartFill), findsNWidgets(3));
      expect(find.byIcon(DsfrIcons.systemArrowRightSLine), findsNothing);
    });

    testWidgets("le titre est un titre de niveau 1 qui reçoit le focus", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);

      await pumpPage(tester);

      expect(tester.getSemantics(find.text("Mes métiers favoris")).headingLevel, 1);
      expect(focusedNodes(), hasLength(1));
      semantics.dispose();
    });

    testWidgets("pendant le chargement, un indicateur annoncé le dit", (tester) async {
      final semantics = tester.ensureSemantics();
      final attente = Completer<List<PropositionMetier>?>();
      when(() => repository.get(any())).thenAnswer((_) => attente.future);

      await pumpPage(tester);

      expect(find.bySemanticsLabel(Strings.orientationFavorisLoadingA11y), findsOneWidget);
      expect(find.byType(OrientationMetierTile), findsNothing);
      attente.complete(favoris);
      await tester.pump();
      semantics.dispose();
    });

    testWidgets("si le chargement échoue, « Réessayer » recharge les favoris", (tester) async {
      when(() => repository.get(any())).thenAnswer((_) async => null);
      await pumpPage(tester);

      expect(find.text(Strings.retry), findsOneWidget);
      expect(find.byType(OrientationMetierTile), findsNothing);

      when(() => repository.get(any())).thenAnswer((_) async => favoris);
      await tester.tap(find.text(Strings.retry));
      await tester.pump();
      await tester.pump();

      expect(find.byType(OrientationMetierTile), findsNWidgets(3));
    });

    testWidgets("quand le chargement échoue, « Réessayer » reçoit le focus du lecteur d'écran", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      when(() => repository.get(any())).thenAnswer((_) async => null);

      await pumpPage(tester);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.ancestor(of: find.text(Strings.retry), matching: find.byType(AutoFocusA11y)), findsOneWidget);
      expect(focusedNodes(), hasLength(2));
      semantics.dispose();
    });

    testWidgets("« Réessayer » annonce le chargement qui reprend", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      when(() => repository.get(any())).thenAnswer((_) async => null);
      await pumpPage(tester);
      await tester.pump(const Duration(milliseconds: 200));
      expect(announcements(), [Strings.miscellaneousErrorRetry]);
      final attente = Completer<List<PropositionMetier>?>();
      when(() => repository.get(any())).thenAnswer((_) => attente.future);

      await tester.tap(find.text(Strings.retry));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(announcements(), [Strings.miscellaneousErrorRetry, Strings.orientationFavorisLoadingA11y]);
      attente.complete(favoris);
      await tester.pump();
      semantics.dispose();
    });

    testWidgets("sans aucun favori, la page affiche sur place le contenu des favoris vides", (tester) async {
      when(() => repository.get(any())).thenAnswer((_) async => <PropositionMetier>[]);

      await pumpPage(tester);
      await tester.pumpAndSettle();

      expect(find.byType(OrientationFavorisPage), findsOneWidget);
      expect(find.byType(OrientationAucunFavoriPage), findsNothing);
      expect(find.text("Mes métiers favoris"), findsOneWidget);
      expect(find.text("Aucun métier en favori pour l'instant"), findsOneWidget);
      expect(find.text("Revoir mes centres d'intérêt"), findsOneWidget);
      expect(find.text("En parler avec mon conseiller"), findsOneWidget);
      expect(find.byType(OrientationMetierTile), findsNothing);
      expect(find.text("Modifier mes centres d'intérêt"), findsNothing);
      expect(navigation.events, ["push"]);
    });
  });

  group("lignes", () {
    testWidgets("chaque ligne est un bouton nommé « métier, raison » et le cœur un bouton à part", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      final ligne = tester
          .getSemantics(find.bySemanticsLabel("Boulanger / Boulangère, Tu aimes cuisiner"))
          .getSemanticsData();
      final coeur = tester
          .getSemantics(find.bySemanticsLabel("Retirer Boulanger / Boulangère de mes favoris"))
          .getSemanticsData();

      expect(ligne.flagsCollection.isButton, isTrue);
      expect(ligne.hasAction(SemanticsAction.tap), isTrue);
      expect(coeur.flagsCollection.isButton, isTrue);
      expect(coeur.hasAction(SemanticsAction.tap), isTrue);
      expect(find.bySemanticsLabel(RegExp("🍳|🐶|🌳")), findsNothing);
      semantics.dispose();
    });

    testWidgets("toucher une ligne ouvre la fiche du métier sans J'aime ni Je passe", (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text("Soigneur animalier / Soigneuse animalière"));
      await tester.pumpAndSettle();

      expect(find.byType(OrientationMetierDetailPage), findsOneWidget);
      expect(find.text(Strings.orientationJaime), findsNothing);
      expect(find.text(Strings.orientationJePasse), findsNothing);
    });

    testWidgets("« Modifier mes centres d'intérêt » ouvre les questions", (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text("Modifier mes centres d'intérêt"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(OrientationQuestionsPage), findsOneWidget);
    });
  });

  group("retrait d'un favori", () {
    testWidgets("le cœur retire le métier de la liste, demande le retrait à l'API et affiche le bandeau", (
      tester,
    ) async {
      await pumpPage(tester);

      await retirerMetier(tester, "Jardinier paysagiste / Jardinière paysagiste");

      verify(() => repository.retirer("id", "A1203")).called(1);
      expect(find.byType(OrientationMetierTile), findsNWidgets(2));
      expect(find.text("Jardinier paysagiste / Jardinière paysagiste"), findsNothing);
      expect(find.text("Jardinier paysagiste est retiré de tes favoris."), findsOneWidget);
      expect(find.text("Modifier mes centres d'intérêt"), findsOneWidget);
    });

    testWidgets("le bandeau est annoncé et placé entre le titre et la liste", (tester) async {
      listenToAccessibility(tester);
      await pumpPage(tester);

      await retirerMetier(tester, "Jardinier paysagiste / Jardinière paysagiste");

      expect(announcements(), ["Jardinier paysagiste est retiré de tes favoris."]);
      final bandeau = tester.getTopLeft(find.text("Jardinier paysagiste est retiré de tes favoris.")).dy;
      expect(bandeau, greaterThan(tester.getTopLeft(find.text("Mes métiers favoris")).dy));
      expect(bandeau, lessThan(tester.getTopLeft(find.text("Boulanger / Boulangère")).dy));
    });

    testWidgets("la croix « Fermer » du bandeau le ferme", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);
      await retirerMetier(tester, "Jardinier paysagiste / Jardinière paysagiste");

      await tester.tap(find.bySemanticsLabel("Fermer"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text("Jardinier paysagiste est retiré de tes favoris."), findsNothing);
      expect(find.byType(OrientationMetierTile), findsNWidgets(2));
      semantics.dispose();
    });

    testWidgets("la croix du bandeau remet le focus sur le titre de la page", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      await pumpPage(tester);
      final titre = focusedNodes().single;
      await retirerMetier(tester, "Jardinier paysagiste / Jardinière paysagiste");
      accessibilityMessages.clear();

      await tester.tap(find.bySemanticsLabel("Fermer"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(focusedNodes(), [titre]);
      semantics.dispose();
    });

    testWidgets("un retrait refusé ne déplace pas le focus sur le titre", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      when(() => repository.retirer(any(), any())).thenAnswer((_) async => false);
      await pumpPage(tester);
      final titre = focusedNodes().single;
      accessibilityMessages.clear();

      await retirerMetier(tester, "Jardinier paysagiste / Jardinière paysagiste");
      await tester.pump(const Duration(milliseconds: 200));

      expect(focusedNodes(), isNot(contains(titre)));
      await tester.pump(const Duration(seconds: 1));
      semantics.dispose();
    });

    testWidgets("le focus passe à la ligne suivante", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      await pumpPage(tester);
      accessibilityMessages.clear();

      await retirerMetier(tester, "Boulanger / Boulangère");

      expect(focusedNodes(), [
        nodeIdOf(tester, "Soigneur animalier / Soigneuse animalière, Tu aimes t'occuper d'animaux"),
      ]);
      semantics.dispose();
    });

    testWidgets("quand la ligne retirée était la dernière, le focus passe à la précédente", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      await pumpPage(tester);
      accessibilityMessages.clear();

      await retirerMetier(tester, "Jardinier paysagiste / Jardinière paysagiste");

      expect(focusedNodes(), [
        nodeIdOf(tester, "Soigneur animalier / Soigneuse animalière, Tu aimes t'occuper d'animaux"),
      ]);
      semantics.dispose();
    });

    testWidgets("quand le dernier favori est retiré, le focus passe au titre de la page", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      when(() => repository.get(any())).thenAnswer((_) async => [boulanger]);
      await pumpPage(tester);
      final titre = focusedNodes().single;
      accessibilityMessages.clear();

      await retirerMetier(tester, "Boulanger / Boulangère");
      await tester.pump(const Duration(milliseconds: 200));

      expect(focusedNodes(), [titre]);
      semantics.dispose();
    });

    testWidgets("un retrait refusé remet le métier à sa place, sans bandeau, avec un message d'erreur", (tester) async {
      when(() => repository.retirer(any(), any())).thenAnswer((_) async => false);
      await pumpPage(tester);

      await retirerMetier(tester, "Soigneur animalier / Soigneuse animalière");

      expect(find.byType(OrientationMetierTile), findsNWidgets(3));
      expect(
        tester.getTopLeft(find.text("Soigneur animalier / Soigneuse animalière")).dy,
        greaterThan(tester.getTopLeft(find.text("Boulanger / Boulangère")).dy),
      );
      expect(find.text("Soigneur animalier est retiré de tes favoris."), findsNothing);
      expect(find.text(Strings.orientationFavoriRetraitRefuse("Soigneur animalier")), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("retirer le dernier favori affiche le bandeau, l'annonce et montre les favoris vides sur place", (
      tester,
    ) async {
      listenToAccessibility(tester);
      when(() => repository.get(any())).thenAnswer((_) async => [boulanger]);
      await pumpPage(tester);

      await retirerMetier(tester, "Boulanger / Boulangère");
      await tester.pumpAndSettle();

      verify(() => repository.retirer("id", "D1102")).called(1);
      expect(find.byType(OrientationFavorisPage), findsOneWidget);
      expect(find.text("Mes métiers favoris"), findsOneWidget);
      expect(find.text("Boulanger est retiré de tes favoris."), findsOneWidget);
      expect(announcements(), ["Boulanger est retiré de tes favoris."]);
      expect(find.text("Aucun métier en favori pour l'instant"), findsOneWidget);
      expect(find.text("Revoir mes centres d'intérêt"), findsOneWidget);
      expect(find.byType(OrientationMetierTile), findsNothing);
      expect(navigation.events, ["push"]);
    });

    testWidgets("le bandeau reste affiché au-dessus des favoris vides et se ferme par la croix", (tester) async {
      final semantics = tester.ensureSemantics();
      when(() => repository.get(any())).thenAnswer((_) async => [boulanger]);
      await pumpPage(tester);
      await retirerMetier(tester, "Boulanger / Boulangère");

      expect(
        tester.getTopLeft(find.text("Boulanger est retiré de tes favoris.")).dy,
        lessThan(tester.getTopLeft(find.text("Aucun métier en favori pour l'instant")).dy),
      );
      await tester.tap(find.bySemanticsLabel("Fermer"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text("Boulanger est retiré de tes favoris."), findsNothing);
      expect(find.text("Aucun métier en favori pour l'instant"), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("un retrait refusé du dernier favori remet le métier et affiche le message d'erreur", (tester) async {
      final reponse = Completer<bool>();
      when(() => repository.retirer(any(), any())).thenAnswer((_) => reponse.future);
      when(() => repository.get(any())).thenAnswer((_) async => [boulanger]);
      await pumpPage(tester);
      await retirerMetier(tester, "Boulanger / Boulangère");
      expect(find.text("Aucun métier en favori pour l'instant"), findsOneWidget);

      reponse.complete(false);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(OrientationMetierTile), findsOneWidget);
      expect(find.text("Boulanger / Boulangère"), findsOneWidget);
      expect(find.text("Boulanger est retiré de tes favoris."), findsNothing);
      expect(find.text("Aucun métier en favori pour l'instant"), findsNothing);
      expect(find.text(Strings.orientationFavoriRetraitRefuse("Boulanger")), findsOneWidget);
      expect(navigation.events, ["push"]);
      await tester.pump(const Duration(seconds: 1));
    });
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
          await retirerMetier(tester, "Jardinier paysagiste / Jardinière paysagiste");

          expect(tester.takeException(), isNull);
          for (final texte in [
            "Jardinier paysagiste est retiré de tes favoris.",
            "Soigneur animalier / Soigneuse animalière",
            "Modifier mes centres d'intérêt",
          ]) {
            await tester.ensureVisible(find.text(texte));
            await tester.pump();
            expect(find.text(texte).hitTestable(), findsOneWidget, reason: texte);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets("sans favori, pas de débordement à 200 % sur un écran de 320 dp, tout s'atteint en défilant", (
      tester,
    ) async {
      useScreen(tester, size: const Size(320, 568), textScale: 2);
      when(() => repository.get(any())).thenAnswer((_) async => <PropositionMetier>[]);

      await pumpPage(tester);

      expect(tester.takeException(), isNull);
      for (final texte in ["Revoir mes centres d'intérêt", "En parler avec mon conseiller"]) {
        await tester.ensureVisible(find.text(texte));
        await tester.pump();
        expect(find.text(texte).hitTestable(), findsOneWidget, reason: texte);
      }
      expect(tester.takeException(), isNull);
    });
  });
}

class _NavigationSpy extends NavigatorObserver {
  final List<String> events = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => events.add("push");

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => events.add("replace");

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => events.add("pop");
}
