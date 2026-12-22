import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/pages/login_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/drawables/app_logo.dart';
import 'package:pass_emploi_app/widgets/onboarding/onboarding_background.dart';

import '../dsl/app_state_dsl.dart';

void main() {
  testWidgets('pass emploi conserve sa marque, son texte et la connexion France Travail uniquement', (tester) async {
    await tester.pumpWidget(
      StoreProvider<AppState>(store: givenPassEmploiState().store(), child: const MaterialApp(home: LoginPage())),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingBackground), findsNothing);
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.text(Strings.loginPassEmploiTitle), findsOneWidget);
    expect(find.text(Strings.loginPassEmploiSubtitle), findsOneWidget);
    expect(find.text(Strings.loginPassEmploiDescription), findsOneWidget);
    expect(find.text(Strings.loginBottomSeetFranceTravailButton), findsOneWidget);
    expect(find.text(Strings.loginBottomSeetMissionLocaleButton), findsNothing);
    expect(find.text(Strings.loginChooseAccountTitle), findsNothing);
    expect(find.text(Strings.loginInviteActionCta), findsNothing);
    expect(find.text(Strings.accessibilityNotConform), findsOneWidget);
  });


  // A11y 10.2 (E07) : après le dernier élément, TalkBack reboucle sur le premier élément VISIBLE de l'écran. Contenu
  // défilé jusqu'en bas (panneau « Informations légales » déplié), le bloc marque doit rester visible pour recevoir ce
  // focus et ramener le contenu en haut ; sinon la lecture reprenait au milieu de l'écran.
  for (final textScale in [1.0, 2.0]) {
    testWidgets(
        'contenu défilé (texte à ${(textScale * 100).round()} %) : le bloc marque reste le premier élément visible et '
        'ramène le contenu en haut', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        StoreProvider<AppState>(store: givenState().store(), child: MaterialApp(home: LoginPage())),
      );
      await tester.ensureVisible(find.text(Strings.legalInformation));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.legalInformation));
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade)).crossFadeState, CrossFadeState.showSecond);
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(position.maxScrollExtent, greaterThan(0));
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      expect(find.text(Strings.accessibilityPartiallyConform).hitTestable(), findsOneWidget);

      bool visible(SemanticsNode node) => !node.isInvisible && !node.getSemanticsData().flagsCollection.isHidden;
      final firstVisible = tester.semantics.simulatedAccessibilityTraversal().firstWhere(visible);
      expect(firstVisible.label, Strings.republiqueFrancaise);

      firstVisible.owner!.performAction(firstVisible.id, SemanticsAction.didGainAccessibilityFocus);
      await tester.pump();

      expect(position.pixels, 0);
      final traversal = tester.semantics.simulatedAccessibilityTraversal().where(visible).map((n) => n.label).toList();
      expect(traversal.take(3), [Strings.republiqueFrancaise, Strings.splashAppName, Strings.loginChooseAccountTitle]);
      semantics.dispose();
    });
  }
}
