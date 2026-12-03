import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/poc_compteur_heures/compteur_anneaux.dart';
import 'package:pass_emploi_app/presentation/comptage_des_heures_card_view_model.dart';

import '../doubles/fixtures.dart';
import '../dsl/app_state_dsl.dart';

const _mention = "Objectif 15h · Actualisé il y a 5 min";

Widget _app(Widget compteur, {bool sansAnimation = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: sansAnimation),
      child: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: compteur),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget compteur, {bool sansAnimation = false}) async {
  await tester.pumpWidget(_app(compteur, sansAnimation: sansAnimation));
  await tester.pump();
}

void main() {
  setUp(() {
    PocCompteurMemoire.stockageActif = false;
    PocCompteurMemoire.oublier();
  });

  group("paliers de la maquette (Figma POC-DSFR 412:19831), selon les heures validées", () {
    test("😶 à 0h, 🙂 de 1 à 9h, 😊 de 10 à 14h, 😃 à 15h, 🤩 au-delà", () {
      expect(PocPalierHeures.pour(0), PocPalierHeures.aucune);
      expect(PocPalierHeures.pour(0.5), PocPalierHeures.aucune);
      expect(PocPalierHeures.pour(1), PocPalierHeures.debut);
      expect(PocPalierHeures.pour(9.5), PocPalierHeures.debut);
      expect(PocPalierHeures.pour(10), PocPalierHeures.effort);
      expect(PocPalierHeures.pour(14.9), PocPalierHeures.effort);
      expect(PocPalierHeures.pour(15), PocPalierHeures.objectif);
      expect(PocPalierHeures.pour(15.5), PocPalierHeures.objectif);
      expect(PocPalierHeures.pour(16), PocPalierHeures.depasse);
    });

    test("emojis et messages", () {
      expect(PocPalierHeures.values.map((palier) => palier.emoji), ['😶', '🙂', '😊', '😃', '🤩']);
      expect(PocPalierHeures.values.map((palier) => palier.message), [
        'Commence tes actions\u00A0🚀',
        'Bon début, continue\u00A0💪',
        'Encore un petit effort\u00A0🌟',
        '🎉\u00A0Bravo 15h validées\u00A0!',
        'Objectif dépassé. Bravo\u00A0👏',
      ]);
    });

    test("la semaine commence le lundi", () {
      expect(pocSemaine(DateTime(2026, 11, 30, 8)), '2026-11-30');
      expect(pocSemaine(DateTime(2026, 12, 3)), '2026-11-30');
      expect(pocSemaine(DateTime(2026, 12, 6, 23, 59)), '2026-11-30');
      expect(pocSemaine(DateTime(2027, 1, 2)), '2026-12-28');
    });
  });

  group("carte", () {
    testWidgets("affiche le message, les heures réalisées, validées, l'objectif, et les lit ligne par ligne", (
      tester,
    ) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 1, mention: _mention));
      await tester.pumpAndSettle();

      expect(find.text("🙂"), findsOneWidget);
      expect(find.text("💪"), findsOneWidget);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("réalisées"), findsOneWidget);
      expect(find.text("1h"), findsOneWidget);
      expect(find.text("validée"), findsOneWidget);
      expect(find.text(_mention), findsOneWidget);
      // A11y 1.1 : les emojis ne sont pas lus.
      expect(find.bySemanticsLabel("Bon début, continue"), findsOneWidget);
      expect(find.bySemanticsLabel("10 heures réalisées"), findsOneWidget);
      expect(find.bySemanticsLabel("1 heure validée"), findsOneWidget);
    });

    testWidgets("à 0h, « réalisées » et « validées » restent au pluriel, comme sur la maquette", (tester) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 0, heuresValidees: 0, mention: ""));
      await tester.pumpAndSettle();

      expect(find.text("0h"), findsNWidgets(2));
      expect(find.text("réalisées"), findsOneWidget);
      expect(find.text("validées"), findsOneWidget);
      expect(find.text("😶"), findsOneWidget);
      expect(find.bySemanticsLabel("Commence tes actions"), findsOneWidget);
      expect(find.bySemanticsLabel("0 heures validées"), findsOneWidget);
    });

    testWidgets("la 1re fois de la semaine, les anneaux se remplissent et les chiffres défilent depuis 0", (
      tester,
    ) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));

      expect(tester.hasRunningAnimations, isTrue);
      expect(find.text("0h"), findsNWidgets(2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text("10h"), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    testWidgets("en revenant sur la page avec les mêmes heures, la carte est déjà remplie", (tester) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    testWidgets("en revenant sur la page avec d'autres heures, les anneaux repartent des heures d'avant", (
      tester,
    ) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 14, heuresValidees: 12, mention: ""));

      expect(tester.hasRunningAnimations, isTrue);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text("14h"), findsOneWidget);
      expect(find.text("12h"), findsOneWidget);
      expect(find.text("😊"), findsOneWidget);
    });

    testWidgets("quand les heures arrivent pendant que la page est ouverte, les anneaux avancent jusqu'à l'objectif", (
      tester,
    ) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();

      await tester.pumpWidget(_app(const PocCompteurAnneaux(heuresRealisees: 16, heuresValidees: 15, mention: "")));

      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(find.text("16h"), findsOneWidget);
      expect(find.text("15h"), findsOneWidget);
      expect(find.text("😃"), findsOneWidget);
      expect(find.text("🎉"), findsOneWidget);
      expect(find.bySemanticsLabel("Bravo 15h validées\u00A0!"), findsOneWidget);
    });

    testWidgets("sur un vrai compte, un appui ne change rien", (tester) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PocCompteurAnneaux));
      await tester.pumpAndSettle();

      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    testWidgets("en démo, un appui fait défiler les états de la maquette, puis revient aux heures de la démo", (
      tester,
    ) async {
      await _pump(
        tester,
        const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: "", modeDemo: true),
      );
      await tester.pumpAndSettle();
      expect(find.text("🙂"), findsOneWidget);

      Future<void> appuyer() async {
        await tester.tap(find.byType(PocCompteurAnneaux));
        await tester.pumpAndSettle();
      }

      await appuyer();
      expect(find.text("12h"), findsOneWidget);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("😊"), findsOneWidget);
      expect(find.text("🌟"), findsOneWidget);
      expect(find.bySemanticsLabel("Encore un petit effort"), findsOneWidget);

      await appuyer();
      expect(find.text("15h"), findsNWidgets(2));
      expect(find.text("😃"), findsOneWidget);
      expect(find.text("🎉"), findsOneWidget);

      await appuyer();
      expect(find.text("27h"), findsOneWidget);
      expect(find.text("25h"), findsOneWidget);
      expect(find.text("🤩"), findsOneWidget);
      expect(find.text("👏"), findsOneWidget);
      expect(find.bySemanticsLabel("Objectif dépassé. Bravo"), findsOneWidget);

      await appuyer();
      expect(find.text("0h"), findsNWidgets(2));
      expect(find.text("😶"), findsOneWidget);
      expect(find.text("🚀"), findsOneWidget);

      await appuyer();
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
      expect(find.text("🙂"), findsOneWidget);
    });

    testWidgets("A11y : avec « réduire les animations », tout est déjà en place et rien ne bouge", (tester) async {
      await _pump(
        tester,
        const PocCompteurAnneaux(heuresRealisees: 16, heuresValidees: 15, mention: "", modeDemo: true),
        sansAnimation: true,
      );
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("16h"), findsOneWidget);
      expect(find.text("15h"), findsOneWidget);
      expect(find.text("😃"), findsOneWidget);

      await tester.tap(find.byType(PocCompteurAnneaux));
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("12h"), findsOneWidget);
      expect(find.text("😊"), findsOneWidget);
    });
  });

  group("mémoire du téléphone", () {
    setUp(() {
      PocCompteurMemoire.stockageActif = true;
      FlutterSecureStorage.setMockInitialValues({});
    });
    tearDown(() => PocCompteurMemoire.stockageActif = false);

    testWidgets("après un redémarrage de l'app, les mêmes heures s'affichent sans animation", (tester) async {
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      // L'app redémarre : il ne reste que ce qui est enregistré sur le téléphone.
      PocCompteurMemoire.oublier();
      await _pump(tester, const PocCompteurAnneaux(heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    test("les confettis des 15h : une fois par semaine", () async {
      expect(await PocCompteurMemoire.premiereFeteDeLaSemaine('2026-11-30'), isTrue);
      expect(await PocCompteurMemoire.premiereFeteDeLaSemaine('2026-11-30'), isFalse);
      expect(await PocCompteurMemoire.premiereFeteDeLaSemaine('2026-12-07'), isTrue);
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
