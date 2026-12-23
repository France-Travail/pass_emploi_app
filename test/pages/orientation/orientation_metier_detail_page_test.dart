import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/orientation_fixtures.dart';

void main() {
  OrientationMetierViewModel metier({List<ContexteTravail>? contextesTravail, String? accesEmploi = "Avec un CAP."}) {
    return OrientationMetierViewModel.from(
      contextesTravail == null
          ? mockPropositionMetier(accesEmploi: accesEmploi)
          : mockPropositionMetier(contextesTravail: contextesTravail, accesEmploi: accesEmploi),
      numero: 1,
    );
  }

  testWidgets("J'aime ferme le détail sur la décision", (tester) async {
    DecisionProposition? decision;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => decision = await Navigator.of(
              context,
            ).push<DecisionProposition?>(OrientationMetierDetailPage.route(metier())),
            child: const Text("ouvrir"),
          ),
        ),
      ),
    );
    await tester.tap(find.text("ouvrir"));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.orientationJaime));
    await tester.pumpAndSettle();

    expect(find.byType(OrientationMetierDetailPage), findsNothing);
    expect(decision, DecisionProposition.aime);
  });

  group("consultation", () {
    Future<void> pumpConsultation(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(OrientationMetierDetailPage.consultationRoute(metier())),
              child: const Text("ouvrir"),
            ),
          ),
        ),
      );
      await tester.tap(find.text("ouvrir"));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);
    }

    testWidgets("la fiche est complète mais sans J'aime ni Je passe", (tester) async {
      await pumpConsultation(tester);

      expect(find.text("Boulanger / Boulangère"), findsOneWidget);
      expect(find.text(Strings.orientationQuotidien), findsOneWidget);
      expect(find.text(Strings.orientationJaime), findsNothing);
      expect(find.text(Strings.orientationJePasse), findsNothing);
    });

    testWidgets("à 200 % sur un écran de 320 dp, toujours sans J'aime ni Je passe et sans débordement", (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpConsultation(tester);

      expect(tester.takeException(), isNull);
      expect(find.text(Strings.orientationJaime), findsNothing);
      expect(find.text(Strings.orientationJePasse), findsNothing);
    });

    testWidgets("le retour ferme la fiche", (tester) async {
      await pumpConsultation(tester);

      await tester.tap(find.text(Strings.back));
      await tester.pumpAndSettle();

      expect(find.byType(OrientationMetierDetailPage), findsNothing);
    });
  });

  testWidgets("affiche toutes les sections quand la fiche a les données", (tester) async {
    await tester.pumpWidget(MaterialApp(home: OrientationMetierDetailPage(metier: metier())));
    await _laisserPasserLesDelaisA11y(tester);

    expect(find.text(Strings.orientationQuotidien), findsOneWidget);
    expect(find.text(Strings.orientationConditions), findsOneWidget);
    expect(find.text(Strings.orientationOuTuTravailles), findsOneWidget);
    expect(find.text(Strings.orientationPourYAcceder), findsOneWidget);
    expect(find.text(Strings.orientationSource("D1102")), findsOneWidget);
  });

  testWidgets("masque les sections sans données", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OrientationMetierDetailPage(metier: metier(contextesTravail: [], accesEmploi: null)),
      ),
    );
    await _laisserPasserLesDelaisA11y(tester);

    expect(find.text(Strings.orientationConditions), findsNothing);
    expect(find.text(Strings.orientationOuTuTravailles), findsNothing);
    expect(find.text(Strings.orientationPourYAcceder), findsNothing);
  });

  testWidgets("ouvrir la fiche MétierScope la trace avec le code ROME et lance son adresse", (tester) async {
    final events = <OrientationTrackingEvent>[];
    OrientationTrackingEvent.onSend = events.add;
    addTearDown(() => OrientationTrackingEvent.onSend = null);
    final urls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'launch') urls.add((call.arguments as Map)['url'] as String);
        return true;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        null,
      ),
    );
    await tester.pumpWidget(MaterialApp(home: OrientationMetierDetailPage(metier: metier())));
    await _laisserPasserLesDelaisA11y(tester);

    await tester.ensureVisible(find.byType(DsfrLink));
    await tester.tap(find.byType(DsfrLink));
    await tester.pump();

    expect(events, contains(OrientationTrackingEvent.metierScope("D1102")));
    expect(urls, ["https://candidat.francetravail.fr/metierscope/fiche-metier/D1102"]);
  });

  testWidgets("sans adresse https, le lien MétierScope est masqué", (tester) async {
    final sansLien = OrientationMetierViewModel.from(
      PropositionMetier.fromJson({
        "id": "proposition-1",
        "ordre": 1,
        "codeRome": "D1102",
        "libelle": "Boulanger / Boulangère",
        "lienMetierScope": "ftp://exemple.fr",
      }),
      numero: 1,
    );
    await tester.pumpWidget(MaterialApp(home: OrientationMetierDetailPage(metier: sansLien)));
    await _laisserPasserLesDelaisA11y(tester);

    expect(find.byType(DsfrLink), findsNothing);
  });

  testWidgets("en paysage à 130 %, pas de débordement et les boutons suivent le contenu", (tester) async {
    tester.view.physicalSize = const Size(568, 320);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(MaterialApp(home: OrientationMetierDetailPage(metier: metier())));
    await _laisserPasserLesDelaisA11y(tester);

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text(Strings.orientationJaime));
    await tester.pump();
    expect(find.text(Strings.orientationJaime).hitTestable(), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets("pas de débordement à 200 % sur un écran de 320 dp, thème ${brightness.name}", (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: OrientationMetierDetailPage(metier: metier()),
        ),
      );
      await _laisserPasserLesDelaisA11y(tester);

      expect(tester.takeException(), isNull);
      expect(find.text(Strings.orientationJaime), findsOneWidget);
    });
  }
}

// Le focus du lecteur d'écran part après un court délai.
Future<void> _laisserPasserLesDelaisA11y(WidgetTester tester) => tester.pump(const Duration(milliseconds: 200));
