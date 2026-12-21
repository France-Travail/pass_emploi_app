import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_badge.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_checkbox_rich.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_emoji_illustration.dart';
import 'package:pass_emploi_app/presentation/onboarding_questionnaire/onboarding_questionnaire_form_change_notifier.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/group_label_semantics.dart';

class OnboardingQuestionnaireFreinsStep extends StatelessWidget {
  const OnboardingQuestionnaireFreinsStep({super.key, required this.form, this.showBadge = false});

  final OnboardingQuestionnaireFormChangeNotifier form;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Strings.onboardingQuestionnaireFreinsSubtitle,
          style: DsfrTextStyle.bodyMdBold(
            color: DsfrColorDecisions.textTitleGrey(context),
          ),
        ),
        if (showBadge) OnboardingQuestionnaireBadge.indispensable(question: Strings.onboardingQuestionnaireFreinsTitle),
        const SizedBox(height: Margins.spacing_base),
        ...QuestionnaireFrein.values.map(
          (frein) => Padding(
            padding: const EdgeInsets.only(bottom: Margins.spacing_s),
            // A11y 9.6 : chaque choix reprend la question de l'étape, affichée en titre.
            child: GroupLabelSemantics(
              groupLabel: Strings.onboardingQuestionnaireFreinsTitle,
              child: frein.isExclusive
                  ? DsfrRadioRichButton<QuestionnaireFrein>(
                      title: frein.label,
                      value: frein,
                      groupValue: form.draftFreins.contains(frein) ? frein : null,
                      size: DsfrComponentSize.md,
                      isExpanded: true,
                      trailingIcon: OnboardingQuestionnaireEmojiIllustration(
                        emoji: frein.emoji,
                        backgroundColor: frein.illustrationColor,
                      ),
                      onChanged: (_) => _selectExclusiveFrein(form, frein),
                    )
                  : OnboardingQuestionnaireCheckboxRich(
                      label: frein.label,
                      size: DsfrComponentSize.md,
                      value: form.draftFreins.contains(frein),
                      trailingIcon: OnboardingQuestionnaireEmojiIllustration(
                        emoji: frein.emoji,
                        backgroundColor: frein.illustrationColor,
                      ),
                      onChanged: (_) => form.toggleFrein(frein),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

void _selectExclusiveFrein(
  OnboardingQuestionnaireFormChangeNotifier form,
  QuestionnaireFrein frein,
) {
  final uncheckedLabels = QuestionnaireFrein.values
      .where((other) => !other.isExclusive && form.draftFreins.contains(other))
      .map((other) => other.label)
      .toList();
  form.toggleFrein(frein);
  if (uncheckedLabels.isNotEmpty && form.draftFreins.contains(frein)) {
    A11yUtils.announce(
      Strings.onboardingQuestionnaireFreinsUncheckedA11y(uncheckedLabels),
    );
  }
}
