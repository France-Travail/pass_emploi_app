import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_actions.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_middleware.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/comptage_des_heures.dart';
import 'package:pass_emploi_app/presentation/comptage_des_heures_card_view_model.dart';
import 'package:pass_emploi_app/presentation/compteur_memoire.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/comptage_des_heures_card.dart';
import 'package:pass_emploi_app/widgets/compteur_anneaux.dart';
import 'package:redux/redux.dart';

import '../doubles/fixtures.dart';
import '../doubles/mocks.dart';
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
    FlutterSecureStorage.setMockInitialValues({});
  });

  group("paliers de la maquette, selon les heures validées", () {
    test("😶 à 0h, 🙂 de 1 à 9h, 😊 de 10 à 14h, 😃 à 15h, 🤩 au-delà", () {
      expect(PalierHeures.pour(0), PalierHeures.aucune);
      expect(PalierHeures.pour(0.5), PalierHeures.aucune);
      expect(PalierHeures.pour(1), PalierHeures.debut);
      expect(PalierHeures.pour(9.5), PalierHeures.debut);
      expect(PalierHeures.pour(10), PalierHeures.effort);
      expect(PalierHeures.pour(14.9), PalierHeures.effort);
      expect(PalierHeures.pour(15), PalierHeures.objectif);
      expect(PalierHeures.pour(15.5), PalierHeures.objectif);
      expect(PalierHeures.pour(16), PalierHeures.depasse);
    });

    test("emojis et messages", () {
      expect(PalierHeures.values.map((palier) => palier.emoji), ['😶', '🙂', '😊', '😃', '🤩']);
      expect(PalierHeures.values.map((palier) => palier.message), [
        'Commence tes actions\u00A0🚀',
        'Bon début, continue\u00A0💪',
        'Encore un petit effort\u00A0🌟',
        '🎉\u00A0Bravo 15h validées\u00A0!',
        'Objectif dépassé. Bravo\u00A0👏',
      ]);
    });

    test("la semaine commence le lundi", () {
      expect(semaineCompteur(DateTime(2026, 11, 30, 8)), '2026-11-30');
      expect(semaineCompteur(DateTime(2026, 12, 3)), '2026-11-30');
      expect(semaineCompteur(DateTime(2026, 12, 6, 23, 59)), '2026-11-30');
      expect(semaineCompteur(DateTime(2027, 1, 2)), '2026-12-28');
    });
  });

  group("carte", () {
    testWidgets("affiche le message, les heures réalisées, validées, l'objectif, et les lit ligne par ligne", (
      tester,
    ) async {
      await _pump(
        tester,
        const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 1, mention: _mention),
      );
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
      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 0, heuresValidees: 0, mention: ""));
      await tester.pumpAndSettle();

      expect(find.text("0h"), findsNWidgets(2));
      expect(find.text("réalisées"), findsOneWidget);
      expect(find.text("validées"), findsOneWidget);
      expect(find.text("😶"), findsOneWidget);
      expect(find.bySemanticsLabel("Commence tes actions"), findsOneWidget);
      expect(find.bySemanticsLabel("0 heures validées"), findsOneWidget);
    });

    testWidgets("aucun flash des totaux avant le début de l’animation", (tester) async {
      await tester.pumpWidget(
        _app(const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: _mention)),
      );
      final opacite = find.ancestor(of: find.text(_mention), matching: find.byType(Opacity)).first;
      expect(tester.widget<Opacity>(opacite).opacity, 0);
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(opacite).opacity, 1);
    });

    testWidgets("la 1re fois de la semaine, les anneaux se remplissent et les chiffres défilent depuis 0", (
      tester,
    ) async {
      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));

      expect(tester.hasRunningAnimations, isTrue);
      expect(find.text("0h"), findsNWidgets(2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text("10h"), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    testWidgets("en revenant sur la page avec les mêmes heures, la carte est déjà remplie", (tester) async {
      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    testWidgets("en revenant sur la page avec d'autres heures, les anneaux repartent des heures d'avant", (
      tester,
    ) async {
      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 14, heuresValidees: 12, mention: ""));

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
      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _app(const CompteurAnneaux(profil: 'A', heuresRealisees: 16, heuresValidees: 15, mention: "")),
      );

      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(find.text("16h"), findsOneWidget);
      expect(find.text("15h"), findsOneWidget);
      expect(find.text("😃"), findsOneWidget);
      expect(find.text("🎉"), findsOneWidget);
      expect(find.bySemanticsLabel("Bravo 15h validées\u00A0!"), findsOneWidget);
    });

    testWidgets("sur un vrai compte, un appui ne change rien", (tester) async {
      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pumpAndSettle();

      await tester.tapAt(tester.getCenter(find.byType(CompteurAnneaux)));
      await tester.pumpAndSettle();

      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    testWidgets("en démo, un appui fait défiler les états de la maquette, puis revient aux heures de la démo", (
      tester,
    ) async {
      await _pump(
        tester,
        const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: "", modeDemo: true),
      );
      await tester.pumpAndSettle();
      expect(find.text("🙂"), findsOneWidget);

      Future<void> appuyer() async {
        await tester.tap(find.byType(CompteurAnneaux));
        await tester.pumpAndSettle();
      }

      await appuyer();
      expect(find.text("12h"), findsOneWidget);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("😊"), findsOneWidget);
      expect(find.text("🌟"), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp("Encore un petit effort, 12 heures réalisées, 10 heures validées")),
        findsOneWidget,
      );

      await appuyer();
      expect(find.text("15h"), findsNWidgets(2));
      expect(find.text("😃"), findsOneWidget);
      expect(find.text("🎉"), findsOneWidget);

      await appuyer();
      expect(find.text("27h"), findsOneWidget);
      expect(find.text("25h"), findsOneWidget);
      expect(find.text("🤩"), findsOneWidget);
      expect(find.text("👏"), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp("Objectif dépassé. Bravo, 27 heures réalisées, 25 heures validées")),
        findsOneWidget,
      );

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
        const CompteurAnneaux(profil: 'A', heuresRealisees: 16, heuresValidees: 15, mention: "", modeDemo: true),
        sansAnimation: true,
      );
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("16h"), findsOneWidget);
      expect(find.text("15h"), findsOneWidget);
      expect(find.text("😃"), findsOneWidget);

      await tester.tap(find.byType(CompteurAnneaux));
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("12h"), findsOneWidget);
      expect(find.text("😊"), findsOneWidget);
    });
  });

  for (final (profil, succes) in [('B', true), ('B', false), ('A', true), ('A', false)]) {
    testWidgets(
      "La réponse tardive de A ne modifie ni Redux ni les heures de la nouvelle session de $profil (succès $succes)",
      (tester) async {
        final reponse = Completer<ComptageDesHeures?>();
        final repository = MockComptageDesHeuresRepository();
        when(() => repository.get(userId: 'A')).thenAnswer((_) => reponse.future);
        final store = Store<AppState>(
          reducer,
          initialState: givenState(),
          middleware: [ComptageDesHeuresMiddleware(repository).call],
        );
        store.dispatch(LoginSuccessAction(mockUser(id: 'A')));
        store.dispatch(ComptageDesHeuresRequestAction());
        store.dispatch(LoginSuccessAction(mockUser(id: profil)));
        final heuresSession = mockComptageDesHeures(nbHeuresDeclarees: 3, nbHeuresValidees: 2);
        store.dispatch(ComptageDesHeuresSuccessAction(heuresSession));
        await _pump(tester, StoreProvider<AppState>(store: store, child: const ComptageDesHeuresCard()));
        await tester.pumpAndSettle();
        reponse.complete(succes ? mockComptageDesHeures(nbHeuresDeclarees: 12, nbHeuresValidees: 10) : null);
        await tester.pumpAndSettle();
        expect(store.state.comptageDesHeuresState, ComptageDesHeuresSuccessState(comptageDesHeures: heuresSession));
        expect(await CompteurMemoire(profil).lire(semaineCompteur(DateTime.now())), (3.0, 2.0));
        expect(find.text('2h'), findsOneWidget);
      },
    );
  }

  group("mémoire du téléphone", () {
    testWidgets("après un redémarrage de l'app, les mêmes heures s'affichent sans animation", (tester) async {
      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      // L'app redémarre : il ne reste que ce qui est enregistré sur le téléphone.

      await _pump(tester, const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 8, mention: ""));
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("8h"), findsOneWidget);
    });

    test("les heures et célébrations restent liées au compte et à la semaine", () async {
      const a = CompteurMemoire('A');
      const b = CompteurMemoire('B');
      a.retenir('lundi', (15, 15));
      expect(await b.lire('lundi'), isNull);
      expect(await a.lire('lundi'), (15.0, 15.0));
      expect(await a.lire('suivant'), isNull);
      expect(await a.premiereFeteDeLaSemaine('lundi'), isTrue);
      expect(await b.premiereFeteDeLaSemaine('lundi'), isTrue);
    });

    test("les confettis des 15h : une fois par semaine", () async {
      expect(await const CompteurMemoire('A').premiereFeteDeLaSemaine('2026-11-30'), isTrue);
      expect(await const CompteurMemoire('A').premiereFeteDeLaSemaine('2026-11-30'), isFalse);
      expect(await const CompteurMemoire('A').premiereFeteDeLaSemaine('2026-12-07'), isTrue);
    });
  });

  group("view model", () {
    test("Seul le profil MiLo CEJ utilise le compteur en anneaux", () {
      for (final etat in [
        givenState().loggedInPoleEmploiUser(),
        givenState().loggedInUser(accompagnement: Accompagnement.rsaFranceTravail),
      ]) {
        final vm = ComptageDesHeuresCardViewModel.create(etat.withComptageDesHeuresSuccess().store());
        expect(vm.profilCompteur, isNull);
      }
    });

    test("l’erreur se distingue du chargement et permet de réessayer", () {
      final store = givenState().loggedInMiloUser().withComptageDesHeuresFailure().spyStore();
      final erreur = ComptageDesHeuresCardViewModel.create(store);
      expect(
        erreur,
        isNot(ComptageDesHeuresCardViewModel.create(givenState().withComptageDesHeuresNotInitialized().store())),
      );
      erreur.retry();
      expect(store.dispatchedActions.single, isA<ComptageDesHeuresRequestAction>());
    });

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

      expect(viewModel.profilCompteur, isNotNull);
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
