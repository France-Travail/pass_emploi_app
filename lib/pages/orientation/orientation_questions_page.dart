import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_actions.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_exploration_page.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_questions_form.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_questions_view_model.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/contrast_badge.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/retry.dart';
import 'package:pass_emploi_app/widgets/selectable_tag.dart';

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
            DisplayState.CONTENT when viewModel.questionnaire != null => _Questions(
              questionnaire: viewModel.questionnaire!,
              onVoirLesMetiers: _onVoirLesMetiers,
            ),
            DisplayState.FAILURE => SingleChildScrollView(
              child: AutoFocusA11y(child: Retry(Strings.miscellaneousErrorRetry, viewModel.retry)),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }

  Future<void> _onVoirLesMetiers(BuildContext context, List<String> codesCentreInteret) {
    return Navigator.of(context).push(OrientationExplorationPage.route(codesCentreInteret));
  }
}

class _Questions extends StatefulWidget {
  const _Questions({required this.questionnaire, required this.onVoirLesMetiers});

  final OrientationQuestionnaire questionnaire;
  final Future<void> Function(BuildContext context, List<String> codesCentreInteret) onVoirLesMetiers;

  @override
  State<_Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<_Questions> {
  static const _stepChangeGuard = Duration(milliseconds: 500);

  late OrientationQuestionsForm _form = OrientationQuestionsForm(widget.questionnaire);
  // TalkBack lit une région live dès que son nom change, y compris à son affichage : elle n'est donc active
  // qu'après un choix fait dans l'étape courante.
  bool _choiceMadeInStep = false;
  DateTime? _lastStepChange;

  @override
  Widget build(BuildContext context) {
    final form = _form;
    return PopScope(
      canPop: form.isFirstStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_form.previous());
      },
      child: Tracker(
        // Toute l'étape est remontée exprès : page vue comptée, focus redonné au titre, défilement et bouton remis à zéro.
        key: ValueKey(form.stepIndex),
        tracking: AnalyticsScreenNames.orientationQuestions(form.stepNumber),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Margins.spacing_base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(form: form),
                    const SizedBox(height: Margins.spacing_m),
                    _Compteur(form: form, liveRegion: _choiceMadeInStep),
                    const SizedBox(height: Margins.spacing_base),
                    _Consigne(questionsCount: form.stepsCount, minimumChoices: form.minimumChoices),
                    const SizedBox(height: Margins.spacing_s),
                    Wrap(
                      spacing: Margins.spacing_s,
                      runSpacing: Margins.spacing_s,
                      children: [
                        for (final pastille in form.question.pastilles)
                          SelectableTag(
                            label: pastille.libelle,
                            isSelected: form.isSelected(pastille),
                            onSelectionChanged: (_) => _toggle(pastille),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Margins.spacing_base),
              child: Semantics(
                hint: form.isPrimaryEnabled
                    ? null
                    : Strings.orientationQuestionsVoirLesMetiersHint(form.minimumChoices),
                child: DsfrButton(
                  label: form.primaryLabel,
                  variant: DsfrButtonVariant.primary,
                  size: DsfrComponentSize.lg,
                  onPressed: form.isPrimaryEnabled ? _onPrimary : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggle(OrientationPastille pastille) {
    setState(() {
      _form = _form.toggle(pastille);
      _choiceMadeInStep = true;
    });
  }

  void _goTo(OrientationQuestionsForm form) {
    setState(() {
      _form = form;
      _choiceMadeInStep = false;
      _lastStepChange = clock.now();
    });
  }

  bool _isExplorationOpening = false;

  void _onPrimary() {
    if (_isStepJustChanged) return;
    final form = _form;
    if (!form.isLastStep) {
      _goTo(form.next());
      return;
    }
    if (_isExplorationOpening) return;
    _isExplorationOpening = true;
    OrientationTrackingEvent.voirLesMetiers(choicesCount: form.selectedCount).send();
    widget.onVoirLesMetiers(context, form.codesCentreInteret).whenComplete(() => _isExplorationOpening = false);
  }

  // Le bouton est recréé à chaque étape, donc sans l'anti-rebond du DsfrButton : un double appui sauterait l'étape.
  bool get _isStepJustChanged {
    final lastChange = _lastStepChange;
    return lastChange != null && clock.now().difference(lastChange) < _stepChangeGuard;
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.form});

  final OrientationQuestionsForm form;

  @override
  Widget build(BuildContext context) {
    // A11y 10.2 : à chaque étape, le focus du lecteur d'écran va sur le titre, lu en un seul en-tête.
    return AutoFocusA11y(
      child: Semantics(
        headingLevel: 1,
        label: Strings.orientationQuestionsStepA11y(
          form.stepNumber,
          form.stepsCount,
          form.question.titre,
          form.nextStepTitle,
        ),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsfrSpacings.s3v,
          children: [
            DsfrStepper(
              currentStep: form.stepNumber,
              stepsCount: form.stepsCount,
              stepTitle: form.question.titre,
            ),
            // DsfrStepper affiche cette ligne dans un RichText, qui ne grossit pas avec le texte (A11y 8.2).
            if (form.nextStepTitle case final nextStepTitle?) _NextStep(title: nextStepTitle),
          ],
        ),
      ),
    );
  }
}

class _NextStep extends StatelessWidget {
  const _NextStep({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final color = DsfrColorDecisions.textMentionGrey(context);
    return Text.rich(
      TextSpan(
        text: Strings.orientationQuestionsEtapeSuivante,
        style: DsfrTextStyle.bodyXsBold(color: color),
        children: [
          TextSpan(
            text: title,
            style: DsfrTextStyle.bodyXs(color: color),
          ),
        ],
      ),
    );
  }
}

class _Compteur extends StatelessWidget {
  const _Compteur({required this.form, required this.liveRegion});

  final OrientationQuestionsForm form;
  final bool liveRegion;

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
        liveRegion: liveRegion,
        label: form.compteurLabel,
        excludeSemantics: true,
        child: ContrastBadge(
          label: form.compteurLabel,
          foregroundColor: foreground,
          backgroundColor: enough
              ? DsfrColorDecisions.backgroundContrastSuccess(context)
              : DsfrColorDecisions.backgroundContrastInfo(context),
          icon: enough ? Icon(DsfrIcons.systemCheckboxCircleFill, color: foreground, size: 16) : null,
          padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_s),
        ),
      ),
    );
  }
}

class _Consigne extends StatelessWidget {
  const _Consigne({required this.questionsCount, required this.minimumChoices});

  final int questionsCount;
  final int minimumChoices;

  @override
  Widget build(BuildContext context) {
    final color = DsfrColorDecisions.textTitleGrey(context);
    return Text.rich(
      TextSpan(
        style: DsfrTextStyle.bodyMd(color: color),
        children: [
          const TextSpan(text: Strings.orientationQuestionsConsignePrefixe),
          TextSpan(
            text: Strings.orientationQuestionsConsigneMinimum(minimumChoices),
            style: DsfrTextStyle.bodyMdBold(color: color),
          ),
          TextSpan(text: Strings.orientationQuestionsConsigneSuffixe(questionsCount)),
        ],
      ),
    );
  }
}
