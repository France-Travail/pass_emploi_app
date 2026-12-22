import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_exploration_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/orientation_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  late StoreSpy store;

  Future<void> pumpPage(WidgetTester tester, {Brightness brightness = Brightness.light}) async {
    store = StoreSpy.withState(givenState().loggedInUser().withOrientationExploration(mockExplorationOrientation()));
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: OrientationExplorationPage(codesCentreInteret: ["27"]),
        ),
      ),
    );
    await _laisserPasserLesDelaisA11y(tester);
  }

  List<OrientationExplorationDecisionAction> decisions() =>
      store.dispatchedActions.whereType<OrientationExplorationDecisionAction>().toList();

  testWidgets("demande les métiers des centres d'intérêt choisis à l'ouverture", (tester) async {
    await pumpPage(tester);

    final request = store.dispatchedActions.whereType<OrientationExplorationRequestAction>().single;
    expect(request.codesCentreInteret, ["27"]);
    expect(find.text("Métier 1 sur 3"), findsOneWidget);
  });

  testWidgets("le bouton J'aime décide sur la carte courante, comme le geste", (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(Strings.orientationJaime));
    await tester.pumpAndSettle();
    await _laisserPasserLesDelaisA11y(tester);

    expect(decisions().single.idProposition, "proposition-1");
    expect(decisions().single.decision, DecisionProposition.aime);
  });

  testWidgets("glisser la carte vers la gauche au-delà du seuil vaut Je passe", (tester) async {
    await pumpPage(tester);

    await tester.drag(find.byType(OrientationMetierCard).last, const Offset(-400, 0));
    await tester.pumpAndSettle();
    await _laisserPasserLesDelaisA11y(tester);

    expect(decisions().single.decision, DecisionProposition.passe);
  });

  testWidgets("un petit glissement ne décide rien et la carte revient", (tester) async {
    await pumpPage(tester);

    await tester.timedDrag(
      find.byType(OrientationMetierCard).last,
      const Offset(30, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    await _laisserPasserLesDelaisA11y(tester);

    expect(decisions(), isEmpty);
  });

  testWidgets("la carte du dessous n'est pas lue par le lecteur d'écran", (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);

    expect(find.bySemanticsLabel("Boulanger / Boulangère"), findsOneWidget);
    semantics.dispose();
  });

  for (final brightness in Brightness.values) {
    testWidgets("pas de débordement à 200 % sur un écran de 320 dp, thème ${brightness.name}", (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpPage(tester, brightness: brightness);

      expect(tester.takeException(), isNull);
      expect(find.text(Strings.orientationJaime), findsOneWidget);
    });
  }
}

// Le focus et les annonces du lecteur d'écran partent après un court délai.
Future<void> _laisserPasserLesDelaisA11y(WidgetTester tester) => tester.pump(const Duration(milliseconds: 200));
