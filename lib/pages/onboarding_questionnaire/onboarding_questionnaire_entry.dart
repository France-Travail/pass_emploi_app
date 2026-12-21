import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_logout.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/scroll_to_top_on_a11y_focus.dart';
import 'package:pass_emploi_app/widgets/dsfr/emoji_tile.dart';
import 'package:pass_emploi_app/widgets/onboarding/onboarding_background.dart';

/// Entrée depuis le routeur uniquement. Le formulaire et son suivi ne démarrent qu'après la promesse.
class OnboardingQuestionnaireEntry extends StatefulWidget {
  const OnboardingQuestionnaireEntry({super.key});

  @override
  State<OnboardingQuestionnaireEntry> createState() => _OnboardingQuestionnaireEntryState();
}

class _OnboardingQuestionnaireEntryState extends State<OnboardingQuestionnaireEntry> {
  bool _started = false;

  @override
  Widget build(BuildContext context) {
    final store = StoreProvider.of<AppState>(context);
    final state = store.state;
    final questionnaire = state.onboardingQuestionnaireState;
    final invite = state.isInviteLoginMode();
    if (_started ||
        !state.configurationState.getBrand().isCej ||
        questionnaire is! OnboardingQuestionnaireSuccessState ||
        questionnaire.finished ||
        questionnaire.everFinished ||
        questionnaire.resumedFromApp ||
        questionnaire.answers.answeredStepsCount(withPrenom: invite) > 0) {
      return const OnboardingQuestionnairePage();
    }
    void back() => confirmQuestionnaireLogout(context, store);
    return Theme(
      data: Theme.of(context).brightness == Brightness.dark ? PassEmploiTheme.darkData : PassEmploiTheme.data,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) back();
        },
        child: Scaffold(
          backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
          body: SafeArea(
            child: OnboardingBackground(
              inlinePatterns: true,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ScrollToTopOnA11yFocus(
                          child: DsfrButton(
                            label: Strings.onboardingQuestionnaireBack,
                            icon: DsfrIcons.systemArrowLeftSLine,
                            variant: DsfrButtonVariant.tertiaryWithoutBorder,
                            size: DsfrComponentSize.md,
                            onPressed: back,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _Promesse(
                          count: OnboardingQuestionnaireAnswers.totalStepsCount(withPrenom: invite),
                          accompagne: !invite && state.accompagnement() != Accompagnement.ftEspaceCandidat,
                          onStart: () => setState(() => _started = true),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Promesse extends StatelessWidget {
  const _Promesse({required this.count, required this.accompagne, required this.onStart});

  final int count;
  final bool accompagne;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AutoFocusA11y(
                        child: OnboardingTitle(
                          title: Strings.onboardingPromesseTitle,
                          highlight: Strings.onboardingPromesseHighlight,
                          promise: true,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _tag('📝', Strings.onboardingQuestions(count), .035),
                          _tag('⏱', Strings.onboardingDuree, -.035),
                        ],
                      ),
                      const SizedBox(height: 34),
                      _step(context, 1, Strings.onboardingPromesseSituation, Strings.onboardingPromesseSituationDetail),
                      _step(context, 2, Strings.onboardingPromesseActions, Strings.onboardingPromesseActionsDetail),
                      _step(
                        context,
                        3,
                        Strings.onboardingPromesseChoix,
                        accompagne ? Strings.onboardingPromesseChoixAccompagne : Strings.onboardingPromesseChoixInvite,
                      ),
                      const SizedBox(height: 32),
                      Center(
                        child: Text(
                          Strings.onboardingPromessePlusTard,
                          textAlign: TextAlign.center,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                              .copyWith(height: 24 / 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const OnboardingPatterns(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: DsfrButton(
                    label: Strings.onboardingPromesseCommencer,
                    icon: DsfrIcons.systemArrowRightLine,
                    iconLocation: DsfrButtonIconLocation.right,
                    variant: DsfrButtonVariant.primary,
                    size: DsfrComponentSize.lg,
                    onPressed: onStart,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tag(String emoji, String label, double angle) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xffdddddd)),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [onboardingShadow],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            MediaQuery.withNoTextScaling(
              child: EmojiTile(emoji: emoji, backgroundColor: Colors.white, size: 16, emojiSize: 14),
            ),
            Flexible(
              child: Text(
                label,
                style: const DsfrTextStyle.bodySmBold(color: DsfrColors.grey50).copyWith(height: 24 / 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(BuildContext context, int index, String title, String detail) {
    final diameter = MediaQuery.textScalerOf(context).scale(16) + 16;
    return MergeSemantics(
      child: Stack(
        children: [
          if (index < 3)
            Positioned(
              left: diameter / 2 - 1,
              top: diameter,
              bottom: 0,
              width: 2,
              child: ColoredBox(color: DsfrColorDecisions.borderDefaultGrey(context)),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Container(
                height: diameter,
                width: diameter,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: index.isOdd ? DsfrColors.greenBourgeon925 : DsfrColors.purpleGlycine850,
                  shape: BoxShape.circle,
                ),
                child: Text('$index', style: const DsfrTextStyle.bodyMdBold(color: DsfrColors.grey50)),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 3, bottom: index < 3 ? 16 : 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(title, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
                      Text(
                        detail,
                        style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                            .copyWith(height: 24 / 14),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
