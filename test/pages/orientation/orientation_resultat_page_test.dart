import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_favoris_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_tile.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_resultat_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/orientation_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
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

  List<OrientationMetierViewModel> troisMetiers() {
    final propositions = [
      mockPropositionMetier(
        id: "proposition-1",
        ordre: 1,
        codeRome: "D1102",
        libelle: "Boulanger / Boulangère",
        raisons: const [RaisonProposition(codeCentreInteret: "27", libelle: "Cuisiner")],
      ),
      mockPropositionMetier(
        id: "proposition-2",
        ordre: 2,
        codeRome: "A1501",
        libelle: "Soigneur animalier / Soigneuse animalière",
        raisons: const [RaisonProposition(codeCentreInteret: "17", libelle: "M'occuper d'animaux")],
      ),
      mockPropositionMetier(
        id: "proposition-3",
        ordre: 3,
        codeRome: "A1203",
        libelle: "Jardinier paysagiste / Jardinière paysagiste",
        raisons: const [RaisonProposition(codeCentreInteret: "9", libelle: "Être dans la nature")],
      ),
    ];
    return [
      for (final (index, proposition) in propositions.indexed)
        OrientationMetierViewModel.from(proposition, numero: index + 1),
    ];
  }

  Future<void> pumpPage(
    WidgetTester tester,
    List<OrientationMetierViewModel> metiers, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: OrientationResultatPage(metiers: metiers),
      ),
    );
    await _laisserPasserLesDelaisA11y(tester);
  }

  group("titre", () {
    testWidgets("« Tes 3 métiers » est un titre de niveau 1 qui reçoit le focus", (tester) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);

      await pumpPage(tester, troisMetiers());

      expect(tester.getSemantics(find.text("Tes 3 métiers")).headingLevel, 1);
      expect(accessibilityMessages.where((message) => message["type"] == "focus"), hasLength(1));
      semantics.dispose();
    });

    testWidgets("au singulier, « Ton métier »", (tester) async {
      await pumpPage(tester, [troisMetiers().first]);

      expect(find.text("Ton métier"), findsOneWidget);
      expect(find.textContaining("Tes "), findsNothing);
    });
  });

  group("lignes", () {
    testWidgets("une ligne par métier, avec le libellé et la première raison", (tester) async {
      await pumpPage(tester, troisMetiers());

      expect(find.byType(OrientationMetierTile), findsNWidgets(3));
      expect(find.text("Boulanger / Boulangère"), findsOneWidget);
      expect(find.text("Cuisiner"), findsOneWidget);
      expect(find.text("Soigneur animalier / Soigneuse animalière"), findsOneWidget);
      expect(find.text("Jardinier paysagiste / Jardinière paysagiste"), findsOneWidget);
    });

    testWidgets("l'emoji de la première raison est affiché, un code inconnu garde l'icône générique", (tester) async {
      final inconnu = OrientationMetierViewModel.from(
        mockPropositionMetier(
          raisons: const [RaisonProposition(codeCentreInteret: "999", libelle: "Inconnu")],
        ),
        numero: 1,
      );

      await pumpPage(tester, [...troisMetiers(), inconnu]);

      expect(find.text("🍳"), findsOneWidget);
      expect(find.text("🐶"), findsOneWidget);
      expect(find.text("🌳"), findsOneWidget);
      expect(find.byIcon(DsfrIcons.mapCompass3Line), findsOneWidget);
    });

    testWidgets("chaque ligne est un seul bouton nommé « métier, raison », sans emoji", (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(tester, troisMetiers());

      final ligne = tester.getSemantics(find.bySemanticsLabel("Boulanger / Boulangère, Cuisiner")).getSemanticsData();
      expect(ligne.flagsCollection.isButton, isTrue);
      expect(ligne.hasAction(SemanticsAction.tap), isTrue);
      expect(find.bySemanticsLabel("Boulanger / Boulangère"), findsNothing);
      expect(find.bySemanticsLabel("Cuisiner"), findsNothing);
      expect(find.bySemanticsLabel("Soigneur animalier / Soigneuse animalière, M'occuper d'animaux"), findsOneWidget);
      expect(
        find.bySemanticsLabel("Jardinier paysagiste / Jardinière paysagiste, Être dans la nature"),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp("🍳|🐶|🌳")), findsNothing);
      semantics.dispose();
    });

    testWidgets("toucher une ligne ouvre la fiche du métier sans J'aime ni Je passe", (tester) async {
      await pumpPage(tester, troisMetiers());

      await tester.tap(find.text("Soigneur animalier / Soigneuse animalière"));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);

      expect(find.byType(OrientationMetierDetailPage), findsOneWidget);
      expect(find.text(Strings.orientationQuotidien), findsOneWidget);
      expect(find.text(Strings.orientationJaime), findsNothing);
      expect(find.text(Strings.orientationJePasse), findsNothing);
    });
  });

  group("textes et boutons", () {
    testWidgets("le bandeau, la question et les deux boutons de la maquette", (tester) async {
      await pumpPage(tester, troisMetiers());

      expect(find.text("Ils ressortent de tes réponses et des métiers que tu as aimés."), findsOneWidget);
      expect(find.text("Par lequel tu commences ?"), findsOneWidget);
      expect(find.text("Voir d'autres métiers"), findsOneWidget);
      expect(find.text("Voir tous mes métiers favoris"), findsOneWidget);
    });

    testWidgets("avec un seul métier, ni pluriel dans le bandeau ni question de choix", (tester) async {
      await pumpPage(tester, [troisMetiers().first]);

      expect(find.text("Il ressort de tes réponses et du métier que tu as aimé."), findsOneWidget);
      expect(find.text("Par lequel tu commences ?"), findsNothing);
    });
  });

  group("favoris", () {
    testWidgets("« Voir tous mes métiers favoris » ouvre la liste des favoris", (tester) async {
      final store = StoreSpy.withState(givenState().loggedInUser());
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: MaterialApp(home: OrientationResultatPage(metiers: troisMetiers())),
        ),
      );
      await _laisserPasserLesDelaisA11y(tester);

      await tester.ensureVisible(find.text("Voir tous mes métiers favoris"));
      await tester.tap(find.text("Voir tous mes métiers favoris"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(OrientationFavorisPage), findsOneWidget);
      expect(store.dispatchedActions.whereType<OrientationFavorisRequestAction>(), hasLength(1));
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

          await pumpPage(tester, troisMetiers(), brightness: brightness);

          expect(tester.takeException(), isNull);
          for (final texte in [
            "Jardinier paysagiste / Jardinière paysagiste",
            "Voir d'autres métiers",
            "Voir tous mes métiers favoris",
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

Future<void> _laisserPasserLesDelaisA11y(WidgetTester tester) => tester.pump(const Duration(milliseconds: 200));
