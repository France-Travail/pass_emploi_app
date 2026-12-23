import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart' hide Interval;
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_actions.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_middleware.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/mon_suivi/mon_suivi_actions.dart';
import 'package:pass_emploi_app/models/comptage_des_heures.dart';
import 'package:pass_emploi_app/models/date/interval.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/compteur_repository.dart';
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

  group("carte", () {
    testWidgets("affiche le message, les heures réalisées, validées, l'objectif, et les lit ligne par ligne", (
      tester,
    ) async {
      await _pump(
        tester,
        const CompteurAnneaux(profil: 'A', heuresRealisees: 10, heuresValidees: 1, mention: _mention),
      );
      await tester.pumpAndSettle();

      expect(find.text("😶"), findsOneWidget);
      expect(find.text("🚀"), findsOneWidget);
      expect(find.text("10h"), findsOneWidget);
      expect(find.text("réalisées"), findsOneWidget);
      expect(find.text("1h"), findsOneWidget);
      expect(find.text("validée"), findsOneWidget);
      expect(find.text(_mention), findsOneWidget);
      // A11y 1.1 : les emojis ne sont pas lus.
      expect(find.bySemanticsLabel("Commence tes actions"), findsOneWidget);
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
      expect(find.text("14h"), findsOneWidget);
      expect(find.text("12h"), findsOneWidget);
      expect(find.text("😊"), findsOneWidget);
      expect(find.text("🌟"), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp("Encore un petit effort, 14 heures réalisées, 12 heures validées")),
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
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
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
        expect(await CompteurRepository(profil).lire(semaineCompteur(clock.now())), (3.0, 2.0));
        expect(find.text('2h'), findsOneWidget);
      },
    );
  }

  testWidgets("le lundi le compteur ouvert repart de zéro", (tester) async {
    final reponse = Completer<ComptageDesHeures?>();
    final repository = MockComptageDesHeuresRepository();
    when(() => repository.get(userId: any(named: 'userId'))).thenAnswer((_) => reponse.future);
    final store = givenState()
        .loggedInMiloUser()
        .withComptageDesHeuresSuccess(
          comptageDesHeures: mockComptageDesHeures(nbHeuresDeclarees: 15, nbHeuresValidees: 15),
        )
        .store((f) => f.comptageDesHeuresRepository = repository);
    final memoire = CompteurRepository(store.state.userId()!);
    await _pump(tester, StoreProvider<AppState>(store: store, child: const ComptageDesHeuresCard()));
    await tester.pumpAndSettle();
    final precedente = semaineCompteur(clock.now());
    expect(await memoire.derniereFete(), precedente);
    await tester.pump(const Duration(days: 7));
    final suivante = semaineCompteur(clock.now());
    expect(suivante, isNot(precedente));
    store.dispatch(
      MonSuiviSuccessAction(
        MonSuiviPeriod.current,
        Interval(clock.now(), clock.now().add(const Duration(days: 6))),
        mockMonSuivi(peutVoirLeComptageDesHeures: true),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('15h'), findsNothing);
    expect(await memoire.lire(suivante), isNull);
    expect(await memoire.derniereFete(), precedente);
    reponse.complete(mockComptageDesHeures(nbHeuresDeclarees: 3, nbHeuresValidees: 2));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('0h'), findsNWidgets(2));
    await tester.pumpAndSettle();
    expect(await memoire.lire(suivante), (3, 2));
    expect(await memoire.derniereFete(), precedente);
  });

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
  });
}
