import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_badge.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class OnboardingQuestionnaireCejLoader extends StatelessWidget {
  const OnboardingQuestionnaireCejLoader({super.key, required this.progress, required this.suggestionsCount});

  final double progress;
  final int suggestionsCount;

  @override
  Widget build(BuildContext context) {
    final steps = [
      Strings.onboardingQuestionnaireLoaderStepRead,
      Strings.onboardingRechercheLocale,
      Strings.onboardingTriSuggestions,
      Strings.onboardingPreparationAccueil,
    ];
    final currentStep = (progress * steps.length).ceil().clamp(1, steps.length) - 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final compact = constraints.maxHeight < 740 || scaler.scale(16) > 18;
        final opacity = compact || Theme.of(context).brightness == Brightness.dark ? .14 : 1.0;
        final shortTitle = constraints.maxWidth - 2 * Margins.spacing_m < scaler.scale(30) * 6.5;
        // Le statut et la barre doivent rester visibles dès l'arrivée, même avec le texte à 200 %.
        final progressFirst = constraints.maxHeight < 560 || scaler.scale(16) > 20;
        final bar = LinearProgressIndicator(
          semanticsLabel: Strings.onboardingQuestionnaireLoaderProgression,
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
          backgroundColor: DsfrColorDecisions.backgroundContrastGrey(context),
          color: DsfrColorDecisions.backgroundActiveBlueFrance(context),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -74,
              right: -30,
              child: Opacity(
                opacity: opacity,
                child: SvgPicture.asset(Drawables.onboardingBasRose, excludeFromSemantics: true),
              ),
            ),
            Positioned(
              bottom: -86,
              left: -130,
              child: Opacity(
                opacity: opacity,
                child: SvgPicture.asset(Drawables.onboardingHautVert, excludeFromSemantics: true),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Margins.spacing_m),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Margins.spacing_base,
                    children: [
                      SvgPicture.asset(Drawables.questionnairePoints, excludeFromSemantics: true),
                      const OnboardingQuestionnaireBadge.analyse(),
                      if (progressFirst) bar,
                      _Title(count: suggestionsCount, short: shortTitle),
                      Text(
                        Strings.onboardingTri,
                        style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textDefaultGrey(context))
                            .copyWith(height: 28 / 18),
                      ),
                      if (!progressFirst) bar,
                      Column(
                        spacing: 10,
                        children: [
                          for (final (index, label) in steps.indexed)
                            _Step(
                              label: label,
                              done: index < currentStep || progress == 1,
                              current: index == currentStep && progress < 1,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.count, required this.short});

  final int count;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final style = DsfrTextStyle.headline1(color: DsfrColorDecisions.textTitleGrey(context))
        .copyWith(fontSize: 30, height: 38 / 30);
    final title = short
        ? Strings.onboardingActionsCourtes(count)
        : count > 0
        ? Strings.onboardingSuggestionsTrouvees(count)
        : Strings.onboardingRecherche;
    return Semantics(
      headingLevel: 1,
      label: '${count > 0 ? "$count " : ""}$title ${Strings.onboardingPourToi}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Margins.spacing_base,
        children: [
          if (count > 0)
            Text(
              '$count',
              style: style.copyWith(
                fontSize: 96,
                height: 1,
                color: DsfrColorDecisions.textActionHighBlueFrance(context),
              ),
            ),
          Text.rich(
            TextSpan(
              style: style,
              children: [
                TextSpan(text: '$title '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Container(
                    color: DsfrColors.greenBourgeon925,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    // Le WidgetSpan applique déjà le facteur d’agrandissement.
                    child: Text(
                      Strings.onboardingPourToi,
                      textScaler: TextScaler.noScaling,
                      style: style.copyWith(color: DsfrColors.grey50),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.done, required this.current});

  final String label;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final titleColor = DsfrColorDecisions.textTitleGrey(context);
    return Semantics(
      container: true,
      label: done
          ? Strings.onboardingQuestionnaireLoaderStepDoneA11y(label)
          : current
          ? Strings.onboardingQuestionnaireLoaderStepCurrentA11y(label)
          : Strings.onboardingQuestionnaireLoaderStepPendingA11y(label),
      excludeSemantics: true,
      child: Row(
        spacing: 10,
        children: [
          SizedBox.square(
            dimension: 24,
            child: current
                ? DottedBorder(
                    options: CircularDottedBorderOptions(
                      strokeWidth: 3,
                      borderPadding: const EdgeInsets.all(1.5),
                      dashPattern: const [10, 6.5],
                      color: DsfrColorDecisions.borderActionHighBlueFrance(context),
                    ),
                    child: const SizedBox.expand(),
                  )
                : DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? DsfrColors.greenBourgeon925 : null,
                      border: done ? null : Border.all(color: DsfrColorDecisions.borderDefaultGrey(context), width: 2),
                    ),
                    child: done ? const Icon(Icons.check, color: DsfrColors.grey50, size: 16) : null,
                  ),
          ),
          Expanded(
            child: Text(
              label,
              style: current
                  ? DsfrTextStyle.bodyMdBold(color: titleColor)
                  : DsfrTextStyle.bodyMd(color: done ? titleColor : DsfrColorDecisions.textMentionGrey(context)),
            ),
          ),
        ],
      ),
    );
  }
}
