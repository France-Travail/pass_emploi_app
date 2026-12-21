import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

extension OnboardingQuestionnaireProfile on AppState {
  bool get isAutonomousForActionPlan => isInviteLoginMode() || accompagnement() == Accompagnement.ftEspaceCandidat;

  bool get shouldShowQuestionnaireIntro {
    final questionnaire = onboardingQuestionnaireState;
    if (!configurationState.getBrand().isCej || questionnaire is! OnboardingQuestionnaireSuccessState) return false;
    if (questionnaire.finished || questionnaire.everFinished || questionnaire.resumedFromApp) return false;
    return questionnaire.answers.answeredStepsCount(withPrenom: isInviteLoginMode()) == 0;
  }
}
