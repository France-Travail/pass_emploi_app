import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_cej_loader.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_loader_step.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

void main() {
  const plan = ActionPlan(
    id: 'plan',
    greeting: '',
    objectives: [
      ActionPlanObjective(
        id: '1',
        title: '',
        theme: '',
        actions: [
          ActionPlanAction(id: 'a', label: '', kind: ActionPlanActionKind.advice),
          ActionPlanAction(id: 'b', label: '', kind: ActionPlanActionKind.link),
        ],
      ),
    ],
  );

  Future<Store<AppState>> openWithPreviousPlan(WidgetTester tester, List<dynamic> actions) async {
    final store = Store<AppState>(
      reducer,
      initialState: AppState.initialState().copyWith(actionPlanState: ActionPlanSuccessState(plan)),
      middleware: [
        (store, action, next) {
          actions.add(action);
          next(action);
        },
      ],
    );
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: const MaterialApp(
          home: Scaffold(
            body: OnboardingQuestionnaireLoaderStep(answers: OnboardingQuestionnaireAnswers()),
          ),
        ),
      ),
    );
    return store;
  }

  testWidgets('annonce l’attente une fois et ne montre le nombre d’actions qu’après la génération', (tester) async {
    final actions = <dynamic>[];
    final store = await openWithPreviousPlan(tester, actions);
    final status = find.bySemanticsLabel(Strings.onboardingAnalyse);
    final node = tester.getSemantics(status);
    expect(node.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    expect(find.text('2'), findsNothing);
    expect(actions.whereType<OnboardingQuestionnaireCompleteAction>(), hasLength(1));

    store.dispatch(ActionPlanLoadingAction());
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSemantics(status).id, node.id);
    store.dispatch(ActionPlanSuccessAction(plan));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(AnimationDurations.medium + const Duration(milliseconds: 16));
    expect(find.bySemanticsLabel('2 suggestions d’actions trouvées pour toi.'), findsOneWidget);
    expect(actions.whereType<OnboardingQuestionnaireFinishAction>(), isEmpty);
    await tester.pump(AnimationDurations.medium);
    expect(actions.whereType<OnboardingQuestionnaireFinishAction>(), hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(status, findsNothing);
  });

  for (final result in [ActionPlanSuccessAction(plan), ActionPlanFailureAction()]) {
    testWidgets('la reprise se termine même si ${result.runtimeType} arrive en moins de 50 ms', (tester) async {
      final actions = <dynamic>[];
      final store = await openWithPreviousPlan(tester, actions);
      store.dispatch(ActionPlanLoadingAction());
      store.dispatch(result);
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(actions.whereType<OnboardingQuestionnaireFinishAction>(), hasLength(1));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('un seul statut stable, sans annonce manuelle sur $platform', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        accessibleNavigation: true,
        supportsAnnounce: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final announcements = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (message) async {
        if (message is Map && message['type'] == 'announce') {
          announcements.add((message['data'] as Map)['message'] as String);
        }
        return null;
      });
      addTearDown(() => messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, null));
      final statusIds = <int>{};
      for (final progress in [.1, .2, .3]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: OnboardingQuestionnaireCejLoader(progress: progress, suggestionsCount: 0)),
          ),
        );
        final status = find.bySemanticsLabel(Strings.onboardingAnalyse);
        expect(status, findsOneWidget);
        final node = tester.getSemantics(status);
        statusIds.add(node.id);
        expect(node.getSemanticsData().flagsCollection.isLiveRegion, platform == TargetPlatform.iOS);
        await tester.pump(const Duration(seconds: 1));
      }
      expect(statusIds, hasLength(1));
      expect(announcements, isEmpty);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets('à 200 % sur $size, la progression est visible dès l’arrivée et toutes les étapes défilent', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final count in [0, 27]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: Scaffold(
                body: OnboardingQuestionnaireCejLoader(progress: .75, suggestionsCount: count),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final bar = tester.getRect(find.byType(LinearProgressIndicator));
        expect(bar.top, greaterThanOrEqualTo(0));
        expect(bar.bottom, lessThanOrEqualTo(size.height));
        if (size.width == 320) {
          final expected = count == 0 ? 'Des actions pour toi.' : '27 actions pour toi.';
          expect(find.bySemanticsLabel(expected), findsOneWidget);
        }
      }
      final last = find.text(Strings.onboardingPreparationAccueil);
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
