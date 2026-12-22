import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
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
            onPressed: () async =>
                decision = await Navigator.of(context)
                    .push<DecisionProposition?>(OrientationMetierDetailPage.route(metier())),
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
