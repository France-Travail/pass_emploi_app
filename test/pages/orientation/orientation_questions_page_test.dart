import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart' hide Retry;
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_exploration_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/retry.dart';

import '../../doubles/orientation_questions_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  Future<StoreSpy> pumpPage(WidgetTester tester, {OrientationQuestionsState? state, int minimumChoices = 3}) async {
    final store = StoreSpy.withState(
      givenState().copyWith(
        orientationQuestionsState:
            state ?? OrientationQuestionsSuccessState(mockOrientationQuestionnaire(minimumChoices: minimumChoices)),
      ),
    );
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(home: const Scaffold(body: Text("Accueil"))),
      ),
    );
    tester.state<NavigatorState>(find.byType(Navigator)).push(OrientationQuestionsPage.route());
    await settle(tester);
    return store;
  }

  String titreDeLEtape(int step) => mockOrientationQuestions()[step - 1].titre;

  DsfrButton boutonPrincipal(WidgetTester tester) => tester.widget<DsfrButton>(find.byType(DsfrButton));

  Future<void> continuer(WidgetTester tester) async {
    await tester.tap(find.text(Strings.orientationQuestionsContinuer));
    await settle(tester);
  }

  Future<void> choisir(WidgetTester tester, String libelle) async {
    await tester.ensureVisible(find.text(libelle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(libelle));
    await settle(tester);
  }

  testWidgets('demande les questions à l’ouverture', (tester) async {
    final store = await pumpPage(tester);

    expect(store.dispatchedActions.whereType<OrientationQuestionsRequestAction>(), hasLength(1));
  });

  testWidgets('A11y 10.2 : l’étape et son titre forment un seul titre de niveau 1', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);

    final titre = tester.getSemantics(
      find.bySemanticsLabel(
        Strings.orientationQuestionsStepA11y(1, 3, titreDeLEtape(1), titreDeLEtape(2)),
      ),
    );
    expect(titre.headingLevel, 1);
    semantics.dispose();
  });

  testWidgets('« Continuer » passe à l’étape suivante sans aucun choix', (tester) async {
    await pumpPage(tester);

    await continuer(tester);

    expect(find.text(titreDeLEtape(2)), findsOneWidget);
  });

  group('double appui', () {
    testWidgets('deux appuis rapprochés sur « Continuer » n’avancent que d’une étape', (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(Strings.orientationQuestionsContinuer));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.text(Strings.orientationQuestionsContinuer));
      await settle(tester);

      expect(find.text(titreDeLEtape(2)), findsOneWidget);
      expect(find.text(titreDeLEtape(3)), findsNothing);
    });

    testWidgets('un appui plus tard, une fois l’étape installée, avance bien', (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(Strings.orientationQuestionsContinuer));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text(Strings.orientationQuestionsContinuer));
      await settle(tester);

      expect(find.text(titreDeLEtape(3)), findsOneWidget);
    });
  });

  testWidgets('deux choix dans le même instant sont tous les deux gardés', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(pastilleCuisiner.libelle));
    await tester.tap(find.text(pastilleMains.libelle));
    await settle(tester);

    expect(find.text(Strings.orientationQuestionsCompteurInsuffisant(2, 3).toUpperCase()), findsOneWidget);
  });

  testWidgets('le retour revient à l’étape précédente, puis ferme la page à la première', (tester) async {
    await pumpPage(tester);
    await choisir(tester, pastilleCuisiner.libelle);
    await continuer(tester);

    await tester.tap(find.text(Strings.back));
    await settle(tester);

    expect(find.text(titreDeLEtape(1)), findsOneWidget);
    expect(find.text(Strings.orientationQuestionsCompteurInsuffisant(1, 3).toUpperCase()), findsOneWidget);

    await tester.tap(find.text(Strings.back));
    await settle(tester);

    expect(find.byType(OrientationQuestionsPage), findsNothing);
    expect(find.text("Accueil"), findsOneWidget);
  });

  testWidgets('« Voir les métiers » reste désactivé sous 3 choix au total', (tester) async {
    await pumpPage(tester);
    await choisir(tester, pastilleCuisiner.libelle);
    await continuer(tester);
    await choisir(tester, pastilleAnimaux.libelle);
    await continuer(tester);

    expect(find.text(Strings.orientationQuestionsVoirLesMetiers), findsOneWidget);
    expect(boutonPrincipal(tester).onPressed, isNull);

    await choisir(tester, pastilleVoyages.libelle);

    expect(boutonPrincipal(tester).onPressed, isNotNull);
    expect(find.text(Strings.orientationQuestionsCompteurSuffisant(3).toUpperCase()), findsOneWidget);
  });

  testWidgets('« Voir les métiers » ouvre les cartes avec les codes dans l’ordre de sélection, une seule fois', (
    tester,
  ) async {
    final store = await pumpPage(tester);
    await choisir(tester, pastilleCuisiner.libelle);
    await continuer(tester);
    await choisir(tester, pastilleAnimaux.libelle);
    await continuer(tester);
    await choisir(tester, pastilleVoyages.libelle);
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text(Strings.orientationQuestionsVoirLesMetiers));
    await tester.tap(find.text(Strings.orientationQuestionsVoirLesMetiers), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(OrientationExplorationPage), findsOneWidget);
    final requests = store.dispatchedActions.whereType<OrientationExplorationRequestAction>().toList();
    expect(requests, hasLength(1));
    expect(requests.single.codesCentreInteret, [
      pastilleCuisiner.codeCentreInteret,
      pastilleAnimaux.codeCentreInteret,
      pastilleVoyages.codeCentreInteret,
    ]);
  });

  testWidgets('le seuil de « Voir les métiers » vient du questionnaire', (tester) async {
    await pumpPage(tester, minimumChoices: 2);
    await choisir(tester, pastilleCuisiner.libelle);
    await continuer(tester);
    await tester.pump(const Duration(seconds: 1));
    await continuer(tester);

    expect(boutonPrincipal(tester).onPressed, isNull);

    await choisir(tester, pastilleVoyages.libelle);

    expect(boutonPrincipal(tester).onPressed, isNotNull);
    expect(find.text(Strings.orientationQuestionsCompteurSuffisant(2).toUpperCase()), findsOneWidget);
  });

  group('compteur', () {
    testWidgets('A11y : pas de région live à l’affichage, TalkBack lirait le compteur à l’arrivée', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.orientationQuestionsCompteurInsuffisant(0, 3))),
        isSemantics(isLiveRegion: false),
      );
      semantics.dispose();
    });

    testWidgets('A11y : région live après un choix, lue sans sa mise en majuscules', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      await choisir(tester, pastilleCuisiner.libelle);

      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.orientationQuestionsCompteurInsuffisant(1, 3))),
        isSemantics(isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('A11y : à l’étape suivante, plus de région live tant qu’aucun choix n’y est fait', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);
      await choisir(tester, pastilleCuisiner.libelle);

      await continuer(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.orientationQuestionsCompteurInsuffisant(1, 3))),
        isSemantics(isLiveRegion: false),
      );
      semantics.dispose();
    });
  });

  group('pastilles', () {
    testWidgets('A11y 5.1 : une pastille non choisie est une case à cocher décochée', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      expect(
        tester.getSemantics(find.text(pastilleCuisiner.libelle)),
        isSemantics(
          label: pastilleCuisiner.libelle,
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
          isEnabled: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('A11y 5.1 : une pastille choisie est une case cochée, qu’on peut décocher', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      await choisir(tester, pastilleCuisiner.libelle);

      expect(
        tester.getSemantics(find.text(pastilleCuisiner.libelle)),
        isSemantics(hasCheckedState: true, isChecked: true),
      );

      await choisir(tester, pastilleCuisiner.libelle);

      expect(
        tester.getSemantics(find.text(pastilleCuisiner.libelle)),
        isSemantics(hasCheckedState: true, isChecked: false),
      );
      semantics.dispose();
    });
  });

  testWidgets('A11y 8.2 : « Étape suivante » grossit avec le texte, ce que DsfrStepper ne fait pas', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpPage(tester);

    final paragraph = tester.renderObject<RenderParagraph>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText().startsWith(Strings.orientationQuestionsEtapeSuivante),
      ),
    );

    expect(paragraph.textScaler.scale(10), 20);
    expect(find.textContaining(titreDeLEtape(2)), findsOneWidget);
  });

  testWidgets('« Voir les métiers » désactivé dit combien de réponses choisir, activé n’a plus d’aide', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);
    await choisir(tester, pastilleCuisiner.libelle);
    await choisir(tester, pastilleMains.libelle);
    await continuer(tester);
    await tester.pump(const Duration(seconds: 1));
    await continuer(tester);

    SemanticsNode boutonVoirLesMetiers() =>
        tester.getSemantics(find.bySemanticsLabel(RegExp(Strings.orientationQuestionsVoirLesMetiers)));

    expect(boutonVoirLesMetiers().hint, Strings.orientationQuestionsVoirLesMetiersHint(3));

    await choisir(tester, pastilleVoyages.libelle);

    expect(boutonVoirLesMetiers().hint, isEmpty);
    semantics.dispose();
  });

  testWidgets('en échec, réessayer redemande les questions', (tester) async {
    final store = await pumpPage(tester, state: OrientationQuestionsFailureState());
    store.dispatchedActions.clear();

    expect(find.byType(Retry), findsOneWidget);
    await tester.tap(find.text(Strings.retry));
    await settle(tester);

    expect(store.dispatchedActions.whereType<OrientationQuestionsRequestAction>(), hasLength(1));
  });

  for (final size in const [Size(320, 568), Size(568, 320)]) {
    testWidgets(
      'l’échec reste lisible et « Réessayer » atteignable à 200 % sur ${size.width.toInt()}×${size.height.toInt()}',
      (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final store = await pumpPage(tester, state: OrientationQuestionsFailureState());
        store.dispatchedActions.clear();

        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text(Strings.retry));
        await tester.pumpAndSettle();
        await tester.tap(find.text(Strings.retry));
        await settle(tester);

        expect(store.dispatchedActions.whereType<OrientationQuestionsRequestAction>(), hasLength(1));
      },
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets('pas de débordement à 200 % sur un écran de 320 dp, à chaque étape, thème ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final store = StoreSpy.withState(
        givenState().copyWith(
          orientationQuestionsState: OrientationQuestionsSuccessState(mockOrientationQuestionnaire()),
        ),
      );
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const OrientationQuestionsPage(),
          ),
        ),
      );
      await settle(tester);

      for (var step = 1; step <= 3; step++) {
        expect(tester.takeException(), isNull, reason: "étape $step");
        await choisir(tester, mockOrientationQuestions()[step - 1].pastilles.first.libelle);
        expect(tester.takeException(), isNull, reason: "étape $step, compteur à $step");
        if (step < 3) await continuer(tester);
      }
    });
  }
}

Future<void> settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 200));
}
