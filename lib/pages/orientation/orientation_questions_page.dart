import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_questions_form.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_questions_view_model.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/retry.dart';

class OrientationQuestionsPage extends StatelessWidget {
  const OrientationQuestionsPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (BuildContext context) => const OrientationQuestionsPage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      appBar: const BackAppBar(),
      body: SafeArea(
        child: StoreConnector<AppState, OrientationQuestionsViewModel>(
          onInit: (store) => store.dispatch(OrientationQuestionsRequestAction()),
          converter: OrientationQuestionsViewModel.create,
          distinct: true,
          builder: (context, viewModel) => switch (viewModel.displayState) {
            DisplayState.CONTENT => _Questions(questions: viewModel.questions, onVoirLesMetiers: _onVoirLesMetiers),
            DisplayState.FAILURE => Retry(Strings.miscellaneousErrorRetry, viewModel.retry),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }

  void _onVoirLesMetiers(BuildContext context, List<String> codesCentreInteret) {
    // TODO: pousser OrientationExplorationPage.route(codesCentreInteret) quand la PR 3 (S1-S3) l'aura créée.
  }
}

class _Questions extends StatefulWidget {
  const _Questions({required this.questions, required this.onVoirLesMetiers});

  final List<OrientationQuestion> questions;
  final void Function(BuildContext context, List<String> codesCentreInteret) onVoirLesMetiers;

  @override
  State<_Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<_Questions> {
  late OrientationQuestionsForm _form = OrientationQuestionsForm(widget.questions);

  @override
  Widget build(BuildContext context) {
    final form = _form;
    return PopScope(
      canPop: form.isFirstStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _form = form.previous());
      },
      child: Tracker(
        key: ValueKey(form.stepIndex),
        tracking: AnalyticsScreenNames.orientationQuestions(form.stepNumber),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(form.stepIndex),
                padding: const EdgeInsets.all(Margins.spacing_base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(form: form),
                    const SizedBox(height: Margins.spacing_m),
                    _Compteur(form: form),
                    const SizedBox(height: Margins.spacing_base),
                    _Consigne(questionsCount: form.stepsCount),
                    const SizedBox(height: Margins.spacing_s),
                    Wrap(
                      spacing: Margins.spacing_s,
                      runSpacing: Margins.spacing_s,
                      children: [
                        for (final pastille in form.question.pastilles)
                          DsfrTag(
                            label: pastille.libelle,
                            size: DsfrComponentSize.md,
                            isSelected: form.isSelected(pastille),
                            onSelectionChanged: (_) => setState(() => _form = form.toggle(pastille)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Margins.spacing_base),
              child: DsfrButton(
                // A11y 10.2 : le bouton de l'étape précédente perd son focus lors de son remplacement.
                key: ValueKey(form.stepIndex),
                label: form.primaryLabel,
                variant: DsfrButtonVariant.primary,
                size: DsfrComponentSize.lg,
                onPressed: form.isPrimaryEnabled ? () => _onPrimary(form) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onPrimary(OrientationQuestionsForm form) {
    if (!form.isLastStep) {
      setState(() => _form = form.next());
      return;
    }
    OrientationTrackingEvent.voirLesMetiers(choixCount: form.selectedCount).send();
    widget.onVoirLesMetiers(context, form.codesCentreInteret);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.form});

  final OrientationQuestionsForm form;

  @override
  Widget build(BuildContext context) {
    // A11y 10.2 : à chaque étape, le focus du lecteur d'écran va sur le titre, lu en un seul en-tête.
    return AutoFocusA11y(
      key: ValueKey(form.stepIndex),
      child: Semantics(
        headingLevel: 1,
        label: Strings.orientationQuestionsStepA11y(
          form.stepNumber,
          form.stepsCount,
          form.question.titre,
          form.nextStepTitle,
        ),
        excludeSemantics: true,
        child: DsfrStepper(
          currentStep: form.stepNumber,
          stepsCount: form.stepsCount,
          stepTitle: form.question.titre,
          nextStepTitle: form.nextStepTitle,
        ),
      ),
    );
  }
}

/// DsfrBadge ne permet pas le retour à la ligne du libellé à 200 %.
class _Compteur extends StatelessWidget {
  const _Compteur({required this.form});

  final OrientationQuestionsForm form;

  @override
  Widget build(BuildContext context) {
    final enough = form.hasEnoughChoices;
    final foreground = enough
        ? DsfrColorDecisions.textDefaultSuccess(context)
        : DsfrColorDecisions.textDefaultInfo(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        container: true,
        liveRegion: true,
        label: form.compteurLabel,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: enough
                ? DsfrColorDecisions.backgroundContrastSuccess(context)
                : DsfrColorDecisions.backgroundContrastInfo(context),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_s),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Margins.spacing_xs,
              children: [
                if (enough) Icon(DsfrIcons.systemCheckboxCircleFill, color: foreground, size: 16),
                Flexible(
                  child: Text(
                    form.compteurLabel.toUpperCase(),
                    style: DsfrTextStyle.bodySmBold(color: foreground).copyWith(height: 24 / 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Consigne extends StatelessWidget {
  const _Consigne({required this.questionsCount});

  final int questionsCount;

  @override
  Widget build(BuildContext context) {
    final color = DsfrColorDecisions.textTitleGrey(context);
    return Text.rich(
      TextSpan(
        style: DsfrTextStyle.bodyMd(color: color),
        children: [
          const TextSpan(text: Strings.orientationQuestionsConsignePrefixe),
          TextSpan(
            text: Strings.orientationQuestionsConsigneMinimum(orientationMinimumChoix),
            style: DsfrTextStyle.bodyMdBold(color: color),
          ),
          TextSpan(text: Strings.orientationQuestionsConsigneSuffixe(questionsCount)),
        ],
      ),
    );
  }
}
