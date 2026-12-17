import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_actions.dart';
import 'package:pass_emploi_app/pages/first_lauch_onboarding_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../dsl/app_state_dsl.dart';

void main() {
  testWidgets('TalkBack accède directement à B1 et le cadre de lecture englobe la carte inclinée', (tester) async {
    tester.view.physicalSize = const Size(411, 683);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(411, 683), accessibleNavigation: true),
          child: FirstLaunchOnboardingPage(),
        ),
      ),
    );
    await tester.ensureVisible(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueLabel));
    await tester.pump();
    expect(find.bySemanticsLabel(Strings.splashAppName), findsOneWidget);
    expect(find.text(Strings.firstLaunchOnboardingTitle), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    final card = tester.getSemantics(find.bySemanticsLabel(Strings.onboardingMetier));
    final text = tester.getSize(find.text(Strings.onboardingMetier));
    expect(card.rect.width, greaterThan(text.width + 48));
    expect(card.rect.height, greaterThan(text.height + 16));
  });

  testWidgets('RAAM 7.1 et 10.2 – service, bénéfice, progression et action dans cet ordre sur les 4 pages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    final store = givenState().spyStore();
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(home: FirstLaunchOnboardingPage()),
      ),
    );
    final descriptions = [
      Strings.onboardingActionsDescription,
      Strings.onboardingAidesDescription,
      Strings.onboardingOffresDescription,
      Strings.onboardingConseillerDescription,
    ];
    for (final (index, description) in descriptions.indexed) {
      await tester.tap(find.text(Strings.continueLabel).hitTestable());
      await tester.pumpAndSettle(const Duration(seconds: 1));
      final nodes = tester.semantics.simulatedAccessibilityTraversal().toList();
      final labels = nodes.map((node) => node.label).toList();
      expect(
        labels,
        containsAllInOrder([
          Strings.splashAppName,
          description,
          Strings.onboardingPage(index + 1, 4),
          Strings.continueLabel,
        ]),
      );
      expect(nodes.where((node) => node.label == Strings.splashAppName).single.headingLevel, 1);
      expect(nodes.where((node) => node.headingLevel == 2), hasLength(1));
      final button = nodes.singleWhere((node) => node.label == Strings.continueLabel);
      expect(button.getSemanticsData().flagsCollection.isButton, isTrue);
      expect(button.childrenCount, 0);
      for (
        SemanticsNode? parent = nodes.firstWhere((node) => node.label == description).parent;
        parent != null;
        parent = parent.parent
      ) {
        expect(parent.getSemanticsData().flagsCollection.isButton, isFalse);
      }
      expect(store.dispatchedActions.whereType<FirstLaunchOnboardingFinishAction>(), isEmpty);
    }
    await tester.ensureVisible(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueLabel).hitTestable());
    await tester.pumpAndSettle();
    expect(store.dispatchedActions.whereType<FirstLaunchOnboardingFinishAction>(), hasLength(1));
    semantics.dispose();
  });

  for (final size in [const Size(320, 568), const Size(568, 320), const Size(834, 1194)]) {
    testWidgets('Les quatre bénéfices restent accessibles sur $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = size.width < 600 ? 2 : 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(home: FirstLaunchOnboardingPage()));
      for (var index = 1; index <= 4; index++) {
        final next = find.text(Strings.continueLabel);
        await tester.ensureVisible(next);
        await tester.pumpAndSettle();
        await tester.tap(next.hitTestable());
        await tester.pumpAndSettle(const Duration(seconds: 1));
        expect(find.bySemanticsLabel(Strings.onboardingPage(index, 4)), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
