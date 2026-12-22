import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_entry.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../dsl/app_state_dsl.dart';

void main() {
  Future<void> open(WidgetTester tester, AppState state) async {
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: state.store(),
        child: const MaterialApp(home: OnboardingQuestionnaireEntry()),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
  }

  for (final (mode, accompagnement, count, detail) in [
    (LoginMode.INVITE, Accompagnement.cej, 8, Strings.onboardingPromesseChoixInvite),
    (LoginMode.POLE_EMPLOI, Accompagnement.ftEspaceCandidat, 7, Strings.onboardingPromesseChoixInvite),
    (LoginMode.MILO, Accompagnement.cej, 7, Strings.onboardingPromesseChoixAccompagne),
  ]) {
    testWidgets('Promesse et démarrage du questionnaire pour $mode / $accompagnement', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        givenState()
            .loggedInUser(loginMode: mode, accompagnement: accompagnement)
            .withOnboardingQuestionnaire(finished: false),
      );
      expect(find.bySemanticsLabel(Strings.onboardingQuestions(count)), findsOneWidget);
      expect(find.text(detail), findsOneWidget);
      expect(find.byType(OnboardingQuestionnairePage), findsNothing);
      final start = find.text(Strings.onboardingPromesseCommencer);
      await tester.ensureVisible(start);
      await tester.pumpAndSettle();
      await tester.tap(start);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.byType(OnboardingQuestionnairePage), findsOneWidget);
      expect(find.text(Strings.onboardingPromesseCommencer), findsNothing);
    });
  }

  testWidgets('Retour de la promesse demande confirmation avant la déconnexion', (tester) async {
    await open(tester, givenState().loggedIn().withOnboardingQuestionnaire(finished: false));
    await tester.tap(find.text(Strings.onboardingQuestionnaireBack));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text(Strings.onboardingQuestionnaireLogoutTitle), findsOneWidget);
    await tester.tap(find.text(Strings.onboardingQuestionnaireLogoutCancel));
    await tester.pumpAndSettle();
    expect(find.text(Strings.onboardingPromesseCommencer), findsOneWidget);
  });

  for (final (name, state) in [
    ('pass emploi', givenPassEmploiState().withOnboardingQuestionnaire(finished: false)),
    (
      'reprise après une réponse',
      givenState().loggedIn().withOnboardingQuestionnaire(
        finished: false,
        answers: OnboardingQuestionnaireAnswers(dateNaissance: DateTime(2005)),
      ),
    ),
    (
      'questionnaire déjà terminé sans réponse, puis rouvert',
      givenState().loggedIn().copyWith(
        onboardingQuestionnaireState: OnboardingQuestionnaireSuccessState(
          finished: false,
          everFinished: true,
          answers: const OnboardingQuestionnaireAnswers(),
        ),
      ),
    ),
    (
      'reprise depuis l’accueil',
      givenState().loggedIn().copyWith(
        onboardingQuestionnaireState: OnboardingQuestionnaireSuccessState(
          finished: false,
          resumedFromApp: true,
          answers: const OnboardingQuestionnaireAnswers(),
        ),
      ),
    ),
  ]) {
    testWidgets('Aucune promesse pour $name', (tester) async {
      await open(tester, state);
      expect(find.byType(OnboardingQuestionnairePage), findsOneWidget);
      expect(find.text(Strings.onboardingPromesseCommencer), findsNothing);
    });
  }
}
