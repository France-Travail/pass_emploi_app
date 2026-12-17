import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_badge.dart';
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

  testWidgets('annonce l’attente une fois et ne montre le nombre d’actions qu’après la génération', (tester) async {
    final actions = <dynamic>[];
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

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets('à 200 % le badge et la dernière étape restent lisibles sur $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: Column(
                children: [
                  OnboardingQuestionnaireBadge.indispensable(question: Strings.onboardingQuestionnaireFreinsTitle),
                  const Expanded(child: OnboardingQuestionnaireCejLoader(progress: .75, suggestionsCount: 27)),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final last = find.text(Strings.onboardingPreparationAccueil);
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
