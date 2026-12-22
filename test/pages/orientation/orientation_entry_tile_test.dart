import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_entry_tile.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/spies.dart';

void main() {
  Future<void> pumpTile(WidgetTester tester) async {
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: StoreSpy(),
        child: MaterialApp(
          home: Scaffold(body: OrientationEntryTile(entryPoint: OrientationEntryPoint.accueil)),
        ),
      ),
    );
  }

  testWidgets('la tuile est un seul bouton qui lit le badge, le titre et le sous-titre', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpTile(tester);

    expect(
      tester.getSemantics(find.byType(OrientationEntryTile)),
      isSemantics(
        label: "${Strings.newPillule}, ${Strings.orientationEntryTileTitle}, ${Strings.orientationEntryTileSubtitle}",
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel(Strings.orientationEntryTileTitle), findsNothing);
    semantics.dispose();
  });

  testWidgets('le tap ouvre les questions d’orientation', (tester) async {
    await pumpTile(tester);

    await tester.tap(find.byType(OrientationEntryTile));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(OrientationQuestionsPage), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('pas de débordement à 200 % sur un écran de 320 dp, thème ${brightness.name}', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: OrientationEntryTile(entryPoint: OrientationEntryPoint.accueil),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text(Strings.newPillule.toUpperCase()), findsOneWidget);
    });
  }
}
