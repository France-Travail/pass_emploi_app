import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/features/accueil/accueil_rappel.dart';
import 'package:pass_emploi_app/features/accueil/accueil_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_tracking.dart';
import 'package:pass_emploi_app/features/communications/communications_state.dart';
import 'package:pass_emploi_app/features/onboarding/onboarding_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/accueil/message_informatif.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/onboarding.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/models/rendezvous.dart';
import 'package:pass_emploi_app/presentation/accueil/accueil_item.dart';
import 'package:pass_emploi_app/presentation/accueil/accueil_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/onboarding_questionnaire/onboarding_questionnaire_profile.dart';
import 'package:pass_emploi_app/presentation/onboarding_questionnaire/onboarding_questionnaire_tracker.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

typedef RappelRendezvous = ({Rendezvous rendezvous, bool isSession});

RappelRendezvous? rappelRendezvous(AppState state) {
  final accueil = state.accueilState;
  if (!canShowRappel(state) || accueil is! AccueilSuccessState) return null;
  final now = clock.now();
  final rdv = accueil.accueil.prochainRendezVous;
  final session = accueil.accueil.prochaineSessionMilo;
  final prochainRdv = rdv != null && !rdv.isAnnule && !rdv.date.isBefore(now) ? rdv : null;
  final prochaineSession = session != null && !session.dateDeDebut.isBefore(now) ? session : null;
  if (prochaineSession != null && (prochainRdv == null || !prochaineSession.dateDeDebut.isAfter(prochainRdv.date))) {
    return (rendezvous: prochaineSession.toRendezVous, isSession: true);
  }
  return prochainRdv == null ? null : (rendezvous: prochainRdv, isSession: false);
}

enum InviteAccueilMode { incomplet, partiel, complet }

enum InvitePlanHelp { autonome, accompagne }

enum InvitePlanEmptyKind { failure, loadingFailure, empty }

class InviteAccueilViewModel extends Equatable {
  final DisplayState displayState;
  final InviteAccueilMode mode;
  final RappelRendezvous? rappel;
  final String greeting;
  final int questionnaireAnsweredSteps;
  final int questionnaireStepsCount;
  final ActionPlan? plan;
  final InvitePlanHelp? planHelp;
  String get planTitle => planHelp == null ? Strings.inviteAccueilPlanTitle : Strings.inviteAccueilSuggestionsTitle;
  final String planSubtitle;
  final bool showDiscoveryTile;
  final int discoveryProgressPercent;
  final bool discoveryCompleted;
  final bool showQuestionnaireCard;
  final bool showPlanSection;
  final bool showPlanEmptyState;
  final InvitePlanEmptyKind? planEmptyKind;
  final bool showConseillerCta;
  final bool showModifierButton;
  final bool showExplorerTip;
  final bool showRetry;
  final bool shouldShowAllowNotifications;
  final bool withNewNotifications;
  final bool withNotificationCenter;
  final ActionPlanTrackingEvent? planDisplayEvent;
  final MessageInformatif? messageInformatif;
  final List<RemoteCampagneAccueilItem> remoteCampagnes;
  final VoidCallback retryLoad;
  final void Function(OnboardingQuestionnaireEntryPoint entryPoint) resumeOnboarding;
  final VoidCallback retry;
  final VoidCallback hideDiscovery;
  final VoidCallback onPlanActionExpanded;
  final void Function(String actionId) toggleDone;
  final bool Function(String actionId) doitDeclarer;
  final void Function(String actionId) deleteAction;
  final void Function(String objectiveId) giveObjectiveFeedback;

  const InviteAccueilViewModel({
    required this.displayState,
    required this.mode,
    required this.rappel,
    required this.greeting,
    required this.questionnaireAnsweredSteps,
    required this.questionnaireStepsCount,
    required this.plan,
    required this.planHelp,
    required this.planSubtitle,
    required this.showDiscoveryTile,
    required this.discoveryProgressPercent,
    required this.discoveryCompleted,
    required this.showQuestionnaireCard,
    required this.showPlanSection,
    required this.showPlanEmptyState,
    required this.planEmptyKind,
    required this.showConseillerCta,
    required this.showModifierButton,
    required this.showExplorerTip,
    required this.showRetry,
    required this.shouldShowAllowNotifications,
    required this.withNewNotifications,
    required this.withNotificationCenter,
    required this.planDisplayEvent,
    required this.messageInformatif,
    required this.remoteCampagnes,
    required this.retryLoad,
    required this.resumeOnboarding,
    required this.retry,
    required this.hideDiscovery,
    required this.onPlanActionExpanded,
    required this.toggleDone,
    required this.doitDeclarer,
    required this.deleteAction,
    required this.giveObjectiveFeedback,
  });

  factory InviteAccueilViewModel.create(Store<AppState> store) {
    final inviteState = store.state.onboardingQuestionnaireState;
    final actionPlanState = store.state.actionPlanState;
    final answers = inviteState is OnboardingQuestionnaireSuccessState
        ? inviteState.answers
        : const OnboardingQuestionnaireAnswers();
    // Le prénom n'est demandé qu'à l'invité : le jeune connecté a celui de son compte.
    final withPrenom = store.state.isInviteLoginMode();
    // Mode démo : quelles que soient les réponses, l'accueil reste celui du plan complet, avec « Modifier ».
    final mode = store.state.demoState
        ? InviteAccueilMode.complet
        : switch (answers.completeness(withPrenom: withPrenom)) {
            OnboardingQuestionnaireCompleteness.incomplet => InviteAccueilMode.incomplet,
            OnboardingQuestionnaireCompleteness.partiel => InviteAccueilMode.partiel,
            OnboardingQuestionnaireCompleteness.complet => InviteAccueilMode.complet,
          };

    final plan = actionPlanState is ActionPlanSuccessState ? actionPlanState.plan : null;
    final isFailure = actionPlanState is ActionPlanFailureState;
    final isPlanPersisted = !store.state.isInviteLoginMode();
    // A plan restored from the server comes without the questionnaire answers: it is shown anyway,
    // as well as its loading failure.
    final hasRestoredPlan = plan != null && plan.objectives.isNotEmpty;
    final showPlanSection = mode != InviteAccueilMode.incomplet || hasRestoredPlan || (isPlanPersisted && isFailure);
    final displayState = !showPlanSection
        ? DisplayState.CONTENT
        : switch (actionPlanState) {
            ActionPlanLoadingState() || ActionPlanNotInitializedState() => DisplayState.LOADING,
            _ => DisplayState.CONTENT,
          };

    final hasNoObjectives = plan == null || plan.objectives.isEmpty;
    final showHelp =
        store.state.configurationState.getBrand().isCej &&
        actionPlanState is ActionPlanSuccessState &&
        actionPlanState.showHelp &&
        !hasNoObjectives;
    final helpVariant = store.state.isAutonomousForActionPlan ? InvitePlanHelp.autonome : InvitePlanHelp.accompagne;
    final showPlanEmptyState = showPlanSection && (isFailure || hasNoObjectives);
    final planEmptyKind = !showPlanEmptyState
        ? null
        : isFailure
        ? (isPlanPersisted ? InvitePlanEmptyKind.loadingFailure : InvitePlanEmptyKind.failure)
        : InvitePlanEmptyKind.empty;

    // Before the plan is fetched from server, it is unknown whether the questionnaire must be filled.
    final isQuestionnaireResolved = inviteState is OnboardingQuestionnaireSuccessState;
    final prenom = answers.prenom?.trim().isNotEmpty == true ? answers.prenom : store.state.user()?.firstName;

    final onboarding = store.state.onboardingState.onboarding;
    final showDiscoveryTile = onboarding?.showOnboarding ?? false;
    final visibility = store.state.onboardingStepsVisibility();
    final completedSteps = onboarding != null ? onboarding.completedSteps(visibility) : 0;
    final totalSteps = onboarding != null ? onboarding.totalSteps(visibility) : 1;
    final discoveryProgressPercent = totalSteps == 0 ? 0 : (100 * completedSteps) ~/ totalSteps;
    final discoveryCompleted = onboarding?.isCompleted(visibility) ?? false;

    return InviteAccueilViewModel(
      displayState: displayState,
      mode: mode,
      rappel: rappelRendezvous(store.state),
      greeting: Strings.inviteAccueilGreeting(prenom),
      questionnaireAnsweredSteps: answers.answeredStepsCount(withPrenom: withPrenom),
      questionnaireStepsCount: OnboardingQuestionnaireAnswers.totalStepsCount(withPrenom: withPrenom),
      plan: plan,
      planHelp: showHelp ? helpVariant : null,
      planSubtitle: showHelp
          ? Strings.inviteAccueilSuggestionsSubtitle
          : switch (mode) {
              InviteAccueilMode.incomplet => Strings.inviteAccueilPlanSubtitleIncomplet,
              InviteAccueilMode.partiel => Strings.inviteAccueilPlanSubtitlePartiel,
              InviteAccueilMode.complet => Strings.inviteAccueilPlanSubtitleComplet,
            },
      showDiscoveryTile: showDiscoveryTile,
      discoveryProgressPercent: discoveryProgressPercent,
      discoveryCompleted: discoveryCompleted,
      showQuestionnaireCard: isQuestionnaireResolved && mode != InviteAccueilMode.complet,
      showPlanSection: showPlanSection,
      showPlanEmptyState: showPlanEmptyState,
      planEmptyKind: planEmptyKind,
      // Tuile « Être accompagné par un conseiller ? » : invité seulement, quel que soit l'avancement du questionnaire,
      // sauf collégien, lycéen ou moins de 16 ans. Situation ou date de naissance pas encore renseignée : affichée.
      showConseillerCta: store.state.isInviteLoginMode() && !_isTropJeunePourEtreAccompagne(answers),
      showModifierButton: mode == InviteAccueilMode.complet && !isFailure,
      showExplorerTip: isQuestionnaireResolved && mode == InviteAccueilMode.incomplet,
      showRetry: showPlanEmptyState && isFailure && (isPlanPersisted || answers.canGenerateActionPlan),
      shouldShowAllowNotifications: onboarding?.showNotificationsOnboarding ?? false,
      withNewNotifications: withNewInAppNotifications(store),
      // Temporaire (mise en production du mode invité) : le centre de notifications
      // n'est pas proposé aux invités.
      withNotificationCenter: !store.state.isInviteLoginMode(),
      planDisplayEvent: showPlanSection && displayState == DisplayState.CONTENT
          ? _planDisplayEvent(isFailure: isFailure, plan: plan)
          : null,
      messageInformatif: switch (store.state.communicationsState) {
        final CommunicationsSuccessState state => state.messageInformatif,
        _ => null,
      },
      remoteCampagnes: remoteCampagneAccueilItems(store, store.state),
      retryLoad: () => store.dispatch(ActionPlanRequestAction()),
      resumeOnboarding: (entryPoint) {
        final isUpdate = inviteState is OnboardingQuestionnaireSuccessState && inviteState.everFinished;
        OnboardingQuestionnaireTracker(isUpdate: isUpdate).trackOpening(entryPoint);
        store.dispatch(OnboardingQuestionnaireResumeAction());
      },
      retry: () => store.dispatch(
        isPlanPersisted ? OnboardingQuestionnaireRequestAction() : ActionPlanGenerateAction(answers),
      ),
      hideDiscovery: () => store.dispatch(OnboardingHideAction()),
      onPlanActionExpanded: () => store.dispatch(PlanActionOnboardingCompletedAction()),
      toggleDone: (id) => store.dispatch(ActionPlanToggleDoneAction(id)),
      doitDeclarer: (id) {
        final action = plan?.findAction(id);
        return action != null && !action.done && action.declarationRequise;
      },
      deleteAction: (id) => store.dispatch(ActionPlanDeleteAction(id)),
      giveObjectiveFeedback: (id) => store.dispatch(ActionPlanFeedbackAction(id)),
    );
  }

  @override
  List<Object?> get props => [
    displayState,
    mode,
    rappel,
    greeting,
    questionnaireAnsweredSteps,
    questionnaireStepsCount,
    plan,
    planHelp,
    planSubtitle,
    showDiscoveryTile,
    discoveryProgressPercent,
    discoveryCompleted,
    showQuestionnaireCard,
    showPlanSection,
    showPlanEmptyState,
    planEmptyKind,
    showConseillerCta,
    showModifierButton,
    showExplorerTip,
    showRetry,
    shouldShowAllowNotifications,
    withNewNotifications,
    withNotificationCenter,
    planDisplayEvent,
    messageInformatif,
    remoteCampagnes,
  ];
}

const _ageMinimumEtreAccompagne = 16;

bool _isTropJeunePourEtreAccompagne(OnboardingQuestionnaireAnswers answers) {
  return answers.situation == QuestionnaireSituation.college ||
      answers.situation == QuestionnaireSituation.lycee ||
      answers.isYoungerThan(_ageMinimumEtreAccompagne, clock.now());
}

ActionPlanTrackingEvent _planDisplayEvent({required bool isFailure, required ActionPlan? plan}) {
  if (isFailure) return const ActionPlanTrackingEvent(AnalyticsEventNames.actionPlanFailureAction);
  final objectivesCount = plan?.objectives.where((objective) => objective.actions.isNotEmpty).length ?? 0;
  if (objectivesCount == 0) return const ActionPlanTrackingEvent(AnalyticsEventNames.actionPlanEmptyAction);
  return ActionPlanTrackingEvent(AnalyticsEventNames.actionPlanDisplayedAction, value: objectivesCount);
}
