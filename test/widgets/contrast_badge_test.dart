import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_badge.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/contrast_badge.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget badge) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.all(16), child: badge),
        ),
      ),
    );
  }

  testWidgets('le libellé est affiché en majuscules et passe à la ligne à 200 % sans déborder', (tester) async {
    await pump(
      tester,
      const ContrastBadge(
        label: "un libellé assez long pour tenir sur plusieurs lignes",
        foregroundColor: Colors.black,
        backgroundColor: Colors.yellow,
        icon: Icon(Icons.check, size: 16),
      ),
    );

    expect(find.text("UN LIBELLÉ ASSEZ LONG POUR TENIR SUR PLUSIEURS LIGNES"), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sans icône, seul le libellé est affiché', (tester) async {
    await pump(
      tester,
      const ContrastBadge(label: "ok", foregroundColor: Colors.black, backgroundColor: Colors.yellow),
    );

    expect(find.text("OK"), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('le badge « indispensable » de l’onboarding garde son libellé, sa sémantique et sa mise en page', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, const OnboardingQuestionnaireBadge.indispensable(question: "Ta situation ?"));

    expect(find.text(Strings.onboardingQuestionnaireIndispensable.toUpperCase()), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(OnboardingQuestionnaireBadge)),
      isSemantics(label: "${Strings.onboardingQuestionnaireIndispensable}, Ta situation ?"),
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
