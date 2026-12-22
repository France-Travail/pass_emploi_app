import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_tracking.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/pages/accueil/accueil_changement_profil.dart';
import 'package:pass_emploi_app/pages/accueil/accueil_message_informatif.dart';
import 'package:pass_emploi_app/pages/accueil/remote_campagne_accueil_card.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_empty_state.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_help.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_conseiller_tile.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_discovery_tile.dart';
import 'package:pass_emploi_app/pages/accueil/invite/onboarding_questionnaire_progress_card.dart';
import 'package:pass_emploi_app/pages/accueil/invite/rappel_rendezvous_tile.dart';
import 'package:pass_emploi_app/presentation/accueil/invite_accueil_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/onboarding_questionnaire/onboarding_questionnaire_tracker.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/action_plan_declaration_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/action_plan_feedback_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/notifications_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

class InviteAccueilBody extends StatefulWidget {
  @override
  State<InviteAccueilBody> createState() => _InviteAccueilBodyState();
}

class _InviteAccueilBodyState extends State<InviteAccueilBody> {
  bool _removingPlanHelp = false;
  bool _notificationsBottomSheetShown = false;
  String? _lastPlanDisplayAction;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: isDarkMode ? PassEmploiTheme.darkData : PassEmploiTheme.data,
      child: StoreConnector<AppState, InviteAccueilViewModel>(
        onInit: (store) => store.dispatch(ActionPlanRequestAction()),
        converter: InviteAccueilViewModel.create,
        onInitialBuild: _onViewModel,
        onWillChange: (previous, next) {
          if (previous?.planHelp != null && next.planHelp == null && next.plan?.doneActionIds.isNotEmpty == true) {
            _removingPlanHelp = true;
          }
        },
        onDidChange: (_, viewModel) {
          _removingPlanHelp = false;
          _onViewModel(viewModel);
        },
        distinct: true,
        builder: (context, viewModel) {
          return CustomScrollView(
            physics: StoreProvider.of<AppState>(context).state.configurationState.getBrand().isCej
                ? _PlanHelpScrollPhysics(() => _removingPlanHelp)
                : null,
            slivers: [
              PrimarySliverAppbar(
                title: viewModel.greeting,
                withNewNotifications: viewModel.withNewNotifications,
                withNotificationCenter: viewModel.withNotificationCenter,
              ),
              const SliverToBoxAdapter(child: AccueilChangementProfil()),
              SliverToBoxAdapter(child: _Content(viewModel: viewModel)),
            ],
          );
        },
      ),
    );
  }

  void _onViewModel(InviteAccueilViewModel viewModel) {
    _handleNotificationsBottomSheet(viewModel);
    _trackPlanDisplay(viewModel);
  }

  // Sent once per display state (not on every rebuild, nor when the plan reloads with the same state).
  void _trackPlanDisplay(InviteAccueilViewModel viewModel) {
    final event = viewModel.planDisplayEvent;
    if (event == null || event.action == _lastPlanDisplayAction) return;
    _lastPlanDisplayAction = event.action;
    event.send();
  }

  void _handleNotificationsBottomSheet(InviteAccueilViewModel viewModel) {
    if (!viewModel.shouldShowAllowNotifications || _notificationsBottomSheetShown) return;
    _notificationsBottomSheetShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      NotificationsBottomSheet.show(context);
    });
  }
}

// Lors de la première coche, la hauteur perdue se trouve au-dessus des tâches.
// Compenser pendant la mise en page garde la case dans la zone visible et dans
// l’arbre d’accessibilité, sans déplacer le focus après coup.
class _PlanHelpScrollPhysics extends AlwaysScrollableScrollPhysics {
  const _PlanHelpScrollPhysics(this.removingHelp, {super.parent});

  final bool Function() removingHelp;

  @override
  _PlanHelpScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _PlanHelpScrollPhysics(removingHelp, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    if (removingHelp() && newPosition.maxScrollExtent < oldPosition.maxScrollExtent) {
      final anchor = oldPosition.pixels + newPosition.maxScrollExtent - oldPosition.maxScrollExtent;
      return anchor.clamp(newPosition.minScrollExtent, newPosition.maxScrollExtent);
    }
    return super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.viewModel});

  final InviteAccueilViewModel viewModel;

  Future<void> _onModifierPressed(BuildContext context) async {
    const ActionPlanTrackingEvent(AnalyticsEventNames.actionPlanModifierAction).send();
    final shouldResume = await ActionPlanFeedbackBottomSheet.show(context);
    if (!context.mounted || shouldResume != true) return;
    viewModel.resumeOnboarding(OnboardingQuestionnaireEntryPoint.accueilModifier);
  }

  @override
  Widget build(BuildContext context) {
    if (viewModel.displayState == DisplayState.LOADING) {
      return Padding(
        padding: const EdgeInsets.all(Margins.spacing_xl),
        child: Center(child: CircularProgressIndicator(semanticsLabel: Strings.inviteAccueilPlanLoadingA11y)),
      );
    }

    final questionnaireDescription = viewModel.mode == InviteAccueilMode.incomplet
        ? Strings.inviteAccueilQuestionnaireDescriptionIncomplet
        : Strings.inviteAccueilQuestionnaireDescription;

    return Padding(
      padding: const EdgeInsets.all(Margins.spacing_base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (viewModel.messageInformatif case final messageInformatif?) ...[
            AccueilMessageInformatif(messageInformatif: messageInformatif),
            const SizedBox(height: Margins.spacing_s),
          ],
          for (final campagne in viewModel.remoteCampagnes) ...[
            RemoteCampagneAccueilCard(campagne),
            const SizedBox(height: Margins.spacing_s),
          ],
          if (viewModel.showDiscoveryTile) ...[
            InviteDiscoveryTile(
              progressPercent: viewModel.discoveryProgressPercent,
              isCompleted: viewModel.discoveryCompleted,
              onHide: viewModel.hideDiscovery,
            ),
            const SizedBox(height: Margins.spacing_s),
          ],
          if (viewModel.rappel case final rappel?) ...[
            RappelRendezvousTile(rappel),
            const SizedBox(height: DsfrSpacings.s2w),
          ],
          if (viewModel.showQuestionnaireCard && viewModel.mode == InviteAccueilMode.incomplet) ...[
            OnboardingQuestionnaireProgressCard(
              answeredSteps: viewModel.questionnaireAnsweredSteps,
              stepsCount: viewModel.questionnaireStepsCount,
              onResume: () => viewModel.resumeOnboarding(OnboardingQuestionnaireEntryPoint.accueilIncomplet),
              description: questionnaireDescription,
            ),
            const SizedBox(height: Margins.spacing_s),
          ],
          if (viewModel.showPlanSection) ...[
            Semantics(
              headingLevel: 2,
              child: Text(
                viewModel.planTitle,
                style: viewModel.planHelp == InvitePlanHelp.accompagne
                    ? DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context))
                    : DsfrTextStyle.headline3(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
            ),
            if (!viewModel.showPlanEmptyState) ...[
              SizedBox(height: viewModel.planHelp == null ? Margins.spacing_base : DsfrSpacings.s3v),
              Text(
                viewModel.planSubtitle,
                style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
            ],
            if (viewModel.planHelp case final help?) ...[
              const SizedBox(height: DsfrSpacings.s3v),
              InviteActionPlanHelp(help: help),
              const SizedBox(height: DsfrSpacings.s3v),
            ] else
              const SizedBox(height: Margins.spacing_base),
            if (viewModel.showPlanEmptyState)
              InviteActionPlanEmptyState(
                kind: viewModel.planEmptyKind!,
                showRetry: viewModel.showRetry,
                showModifier: viewModel.showModifierButton,
                onRetry: () {
                  const ActionPlanTrackingEvent(AnalyticsEventNames.actionPlanRetryAction).send();
                  viewModel.retry();
                },
                onModifier: () {
                  const ActionPlanTrackingEvent(AnalyticsEventNames.actionPlanEmptyModifierAction).send();
                  viewModel.resumeOnboarding(OnboardingQuestionnaireEntryPoint.planVideModifier);
                },
              )
            else
              InviteActionPlanSection(
                plan: viewModel.plan,
                onToggleDone: (id) => viewModel.doitDeclarer(id)
                    ? ActionPlanDeclarationBottomSheet.show(context, id)
                    : viewModel.toggleDone(id),
                onDelete: viewModel.deleteAction,
                onFeedback: viewModel.giveObjectiveFeedback,
                onObjectiveExpanded: viewModel.onPlanActionExpanded,
              ),
          ],
          if (viewModel.showQuestionnaireCard && viewModel.mode == InviteAccueilMode.partiel) ...[
            const SizedBox(height: Margins.spacing_base),
            OnboardingQuestionnaireProgressCard(
              answeredSteps: viewModel.questionnaireAnsweredSteps,
              stepsCount: viewModel.questionnaireStepsCount,
              onResume: () => viewModel.resumeOnboarding(OnboardingQuestionnaireEntryPoint.accueilPartiel),
              description: questionnaireDescription,
            ),
          ],
          if (viewModel.showModifierButton && !viewModel.showPlanEmptyState) ...[
            const SizedBox(height: Margins.spacing_base),
            DsfrButton(
              label: Strings.inviteAccueilModifier,
              icon: DsfrIcons.designEditLine,
              variant: DsfrButtonVariant.secondary,
              size: DsfrComponentSize.lg,
              onPressed: () => _onModifierPressed(context),
            ),
          ],
          if (viewModel.showExplorerTip) ...[
            const SizedBox(height: Margins.spacing_s),
            DecoratedBox(
              decoration: BoxDecoration(
                color: DsfrColorDecisions.backgroundDefaultGrey(context),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: DsfrColorDecisions.artworkDecorativeBlueFrance(context)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Margins.spacing_base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A11y 7.1 : titre de l'encart ; A11y 1.1 : l'emoji « 💡 » est décoratif.
                    Semantics(
                      headingLevel: 2,
                      child: Text(
                        Strings.inviteAccueilExplorerTipTitle,
                        semanticsLabel: Strings.inviteAccueilExplorerTipTitle.removeEmojisForScreenReaders(),
                        style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                      ),
                    ),
                    Text(
                      Strings.inviteAccueilExplorerTipBody,
                      style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textTitleGrey(context)),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (viewModel.showConseillerCta) ...[
            const SizedBox(height: Margins.spacing_base),
            const InviteConseillerTile(),
          ],
          const SizedBox(height: Margins.spacing_xl),
        ],
      ),
    );
  }
}
