import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/pages/first_lauch_onboarding_page.dart';
import 'package:pass_emploi_app/ui/strings.dart';

void main() {
  testWidgets('diapositives : « 1jeune 1solution » est le titre de l’écran, pas le texte des diapositives (RAAM 7.1)',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(MaterialApp(home: FirstLaunchOnboardingPage()));
    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    final title = tester.getSemantics(find.bySemanticsLabel(Strings.splashAppName));
    expect(title.headingLevel, 1);
    expect(title.label, Strings.splashAppName);

    final slideText = tester.getSemantics(find.bySemanticsLabel(Strings.firstLaunchOnboardingCardTitle1));
    expect(slideText.headingLevel, 0);

    semantics.dispose();
  });
}
