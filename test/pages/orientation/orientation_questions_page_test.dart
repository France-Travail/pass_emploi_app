import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart' hide Retry;
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/retry.dart';

import '../../doubles/orientation_questions_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  Future<StoreSpy> pumpPage(WidgetTester tester, {OrientationQuestionsState? state}) async {
    final store = StoreSpy.withState(
      givenState().copyWith(
        orientationQuestionsState: state ?? OrientationQuestionsSuccessState(mockOrientationQuestions()),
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

  testWidgets('le compteur est une région live lue sans sa mise en majuscules', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);

    await choisir(tester, pastilleCuisiner.libelle);

    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.orientationQuestionsCompteurInsuffisant(1, 3))),
      isSemantics(isLiveRegion: true),
    );
    semantics.dispose();
  });

  testWidgets('une pastille choisie est annoncée comme sélectionnée', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);

    await choisir(tester, pastilleCuisiner.libelle);

    expect(tester.getSemantics(find.text(pastilleCuisiner.libelle)), isSemantics(isSelected: true));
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
        givenState().copyWith(orientationQuestionsState: OrientationQuestionsSuccessState(mockOrientationQuestions())),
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
