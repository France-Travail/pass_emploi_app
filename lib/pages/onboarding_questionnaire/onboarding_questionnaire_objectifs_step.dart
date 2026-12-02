import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_checkbox_rich.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_emoji_illustration.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/presentation/onboarding_questionnaire/onboarding_questionnaire_form_change_notifier.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/group_label_semantics.dart';

class OnboardingQuestionnaireObjectifsStep extends StatelessWidget {
  const OnboardingQuestionnaireObjectifsStep({super.key, required this.form});

  final OnboardingQuestionnaireFormChangeNotifier form;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // POC (maquette Q5) : les objectifs font les suggestions d'actions.
        if (Brand.isCej()) ...[
          const PocBadge(
            DsfrBadge(
              label: PocOnboardingTextes.questionnaireIndispensable,
              type: DsfrBadgeType.news,
              size: DsfrComponentSize.sm,
              withIcon: true,
            ),
          ),
          const SizedBox(height: Margins.spacing_s),
        ],
        Text(
          Strings.onboardingQuestionnaireObjectifsSubtitle,
          style: DsfrTextStyle.bodyMdBold(
            color: DsfrColorDecisions.textTitleGrey(context),
          ),
        ),
        const SizedBox(height: Margins.spacing_base),
        ...QuestionnaireObjectif.values.map(
          (objectif) => Padding(
            padding: const EdgeInsets.only(bottom: Margins.spacing_s),
            // A11y 9.6 : chaque choix reprend la question de l'étape, affichée en titre.
            child: GroupLabelSemantics(
              groupLabel: Strings.onboardingQuestionnaireObjectifsTitle,
              child: OnboardingQuestionnaireCheckboxRich(
                label: objectif.label,
                size: DsfrComponentSize.md,
                value: form.draftObjectifs.contains(objectif),
                trailingIcon: OnboardingQuestionnaireEmojiIllustration(
                  emoji: objectif.emoji,
                  backgroundColor: objectif.illustrationColor,
                ),
                onChanged: (_) => form.toggleObjectif(objectif),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
