import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/poc_compteur_heures/compteur_anneaux.dart';
import 'package:pass_emploi_app/presentation/comptage_des_heures_card_view_model.dart';

import '../doubles/fixtures.dart';
import '../dsl/app_state_dsl.dart';

Future<void> _pump(WidgetTester tester, Widget compteur, {bool sansAnimation = false}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: sansAnimation),
        child: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: compteur)),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  group("emoji du centre, selon les heures validées", () {
    test("🌱 sans heure, 🙂 jusqu'à 5h, 😊 de 6 à 9h, 💪 de 10 à 14h, 🎉 à partir de 15h", () {
      expect(pocEmojiPourHeuresValidees(0), '🌱');
      expect(pocEmojiPourHeuresValidees(0.5), '🌱');
      expect(pocEmojiPourHeuresValidees(1), '🙂');
      expect(pocEmojiPourHeuresValidees(5), '🙂');
      expect(pocEmojiPourHeuresValidees(6), '😊');
      expect(pocEmojiPourHeuresValidees(9.5), '😊');
      expect(pocEmojiPourHeuresValidees(10), '💪');
      expect(pocEmojiPourHeuresValidees(14), '💪');
      expect(pocEmojiPourHeuresValidees(15), '🎉');
      expect(pocEmojiPourHeuresValidees(22), '🎉');
    });
  });

  group("carte", () {
    testWidgets("affiche les heures réalisées, validées, l'objectif, et les lit ligne par ligne", (tester) async {
      await _pump(
        tester,
        const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 1, mention: "Objectif 15h · Actualisé il y a 5 min"),
      );
      await tester.pumpAndSettle();

      expect(find.text("10h"), findsOneWidget);
      expect(find.text("réalisées"), findsOneWidget);
      expect(find.text("1h"), findsOneWidget);
      expect(find.text("validée"), findsOneWidget);
      expect(find.text("Objectif 15h · Actualisé il y a 5 min"), findsOneWidget);
      expect(find.bySemanticsLabel("10 heures réalisées"), findsOneWidget);
      expect(find.bySemanticsLabel("1 heure validée"), findsOneWidget);
    });

    testWidgets("sur un vrai compte, un appui ne change rien", (tester) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PocCompteurAnneaux));
      await tester.pumpAndSettle();

      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    testWidgets("en démo, un appui fait défiler : objectif atteint, semaine vide, puis les heures de la démo", (
      tester,
    ) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: "", modeDemo: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PocCompteurAnneaux));
      await tester.pumpAndSettle();
      expect(find.text("16h"), findsOneWidget);
      expect(find.text("15h"), findsOneWidget);
      expect(find.text("🎉"), findsOneWidget);

      await tester.tap(find.byType(PocCompteurAnneaux));
      await tester.pumpAndSettle();
      expect(find.text("0h"), findsNWidgets(2));
      expect(find.text("🌱"), findsOneWidget);

      await tester.tap(find.byType(PocCompteurAnneaux));
      await tester.pumpAndSettle();
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
      expect(find.text("😊"), findsOneWidget);
    });

    testWidgets("les anneaux se remplissent à l'ouverture", (tester) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));

      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets("A11y : avec « réduire les animations », rien ne bouge", (tester) async {
      await _pump(
        tester,
        const PocCompteurAnneaux(heuresRealisees: 16, heuresValidees: 15, mention: "", modeDemo: true),
        sansAnimation: true,
      );
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group("view model", () {
    test("donne les heures, l'objectif avec la date d'actualisation, et les activités en cours de calcul", () {
      final store = givenState()
          .loggedInMiloUser()
          .withComptageDesHeuresSuccess(
            comptageDesHeures: mockComptageDesHeures(nbHeuresDeclarees: 10, nbHeuresValidees: 5),
          )
          .store();
      final state = store.state.comptageDesHeuresState as ComptageDesHeuresSuccessState;
      final storeAvecCalcul = givenState()
          .loggedInMiloUser()
          .withDemoMode()
          .copyWith(comptageDesHeuresState: state.copyWith(heuresEnCoursDeCalcul: 2))
          .store();

      final viewModel = ComptageDesHeuresCardViewModel.create(store);
      final viewModelAvecCalcul = ComptageDesHeuresCardViewModel.create(storeAvecCalcul);

      expect(viewModel.nbHeuresDeclarees, 10);
      expect(viewModel.nbHeuresValidees, 5);
      expect(viewModel.mention, startsWith("Objectif 15h · Actualisé "));
      expect(viewModel.heuresEnCoursDeCalculCourt, isNull);
      expect(viewModel.modeDemo, isFalse);
      expect(viewModelAvecCalcul.heuresEnCoursDeCalculCourt, "2 activités en cours de calcul");
      expect(viewModelAvecCalcul.modeDemo, isTrue);
    });
  });
}
