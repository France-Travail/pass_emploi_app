import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_publisher.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/bootstrap/bootstrap_action.dart';
import 'package:pass_emploi_app/features/criteres_recherche_persist/criteres_recherche_persist_actions.dart';
import 'package:pass_emploi_app/features/fonctionnalites/fonctionnalites_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/criteres_recherche_utilisateur.dart';
import 'package:pass_emploi_app/models/fonctionnalite.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/presentation/onboarding_questionnaire/onboarding_questionnaire_tracker.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:pass_emploi_app/repositories/onboarding_questionnaire_repository.dart';
import 'package:redux/redux.dart';

class OnboardingQuestionnaireMiddleware extends MiddlewareClass<AppState> {
  final OnboardingQuestionnaireRepository _repository;
  final ActionPlanRepository _actionPlanRepository;
  final ActionPlanHelpRepository _helpRepository;

  OnboardingQuestionnaireMiddleware(this._repository, this._actionPlanRepository, this._helpRepository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final restoredSession = store.state.loginState is LoginNotInitializedState;
    next(action);

    if (action is BootstrapAction) {
      // Mode démo : une démo fermée sans déconnexion laisse son plan et ses réponses, que le compte suivant reprendrait.
      if (await _actionPlanRepository.getStoredPlanId() == ModeDemoPlanAction.planId) await _clear();
    } else if (action is LoginSuccessAction && action.user.loginMode.isInvite()) {
      if (store.state.configurationState.getBrand().isCej) {
        await _helpRepository.initializeGuestHistory(
          action.user,
          restoredSession: restoredSession,
          demoPlanId: ModeDemoPlanAction.planId,
        );
        if (store.state.user() != action.user) return;
      }
      await _load(store);
    } else if (action is FonctionnalitesSuccessAction && action.actives.contains(Fonctionnalite.planAction)) {
      // Fonctionnalites are fetched at login, at launch when already logged in and back to foreground:
      // the plan is synced with the server each time, unless the questionnaire is being filled.
      if (!_isQuestionnaireInProgress(store)) await _syncWithServer(store);
    } else if (action is RequestLogoutAction) {
      await _clear();
    } else if (action is OnboardingQuestionnaireRequestAction) {
      await _syncWithServer(store);
    } else if (action is OnboardingQuestionnaireCompleteAction) {
      await _complete(store, action.answers);
    } else if (action is OnboardingQuestionnaireFinishAction) {
      store.dispatch(OnboardingQuestionnaireSuccessAction(finished: true, everFinished: true, answers: action.answers));
    } else if (action is OnboardingQuestionnaireResumeAction) {
      await _resume(store);
    } else if (action is OnboardingQuestionnaireCloseResumedAction) {
      await _closeResumed(store);
    } else if (action is OnboardingQuestionnaireAnswersUpdatedAction) {
      await _repository.saveAnswers(action.answers);
    }
  }

  Future<void> _clear() async {
    await _repository.clear();
    await _actionPlanRepository.clear();
  }

  Future<void> _load(Store<AppState> store) async {
    final answers = await _getAnswers(store);
    final finished = await _repository.isFinished();
    final everFinished = await _repository.hasEverFinished();
    store.dispatch(
      OnboardingQuestionnaireSuccessAction(finished: finished, everFinished: everFinished, answers: answers),
    );
  }

  // Le jeune connecté n'a pas d'étape prénom : son questionnaire prend toujours le prénom de son compte.
  Future<OnboardingQuestionnaireAnswers> _getAnswers(Store<AppState> store) async {
    final answers = await _repository.getAnswers();
    final firstName = store.state.user()?.firstName.trim() ?? '';
    if (store.state.isInviteLoginMode() || firstName.isEmpty) return answers;
    return answers.copyWith(prenom: firstName);
  }

  bool _isQuestionnaireInProgress(Store<AppState> store) {
    final state = store.state.onboardingQuestionnaireState;
    return state is OnboardingQuestionnaireSuccessState && !state.finished;
  }

  Future<void> _syncWithServer(Store<AppState> store) async {
    final userId = store.state.userId();
    if (userId == null || store.state.isInviteLoginMode()) return _load(store);

    final publisher = ActionPlanPublisher(store, _helpRepository);
    // A plan already displayed is refreshed silently, and so is a retry after a failure:
    // a loading state before the questionnaire is loaded would replace the app by the splash screen.
    final actionPlanState = store.state.actionPlanState;
    if (actionPlanState is! ActionPlanSuccessState && actionPlanState is! ActionPlanFailureState) {
      store.dispatch(ActionPlanLoadingAction());
    }
    switch (await _actionPlanRepository.fetch(userId)) {
      case ActionPlanFetchFound(:final plan):
        if (!publisher.isCurrent) return;
        await _repository.setFinished(true);
        await publisher.publish(plan);
        if (!publisher.isCurrent) return;
        await _restoreAnswers(userId);
        await _load(store);
      case ActionPlanFetchNotFound():
        // Un plan était attendu (les réponses sauvegardées permettent d'en générer un) mais il manque côté
        // serveur : on rejoue le questionnaire. Sans plan attendu (étapes toutes passées), il reste terminé.
        if (await _repository.isFinished() && (await _repository.getAnswers()).canGenerateActionPlan) {
          await _repository.setFinished(false);
          await _actionPlanRepository.clear();
        }
        store.dispatch(ActionPlanEmptyAction());
        await _load(store);
      case ActionPlanFetchFailure():
        store.dispatch(ActionPlanFailureAction());
    }
  }

  // Le serveur enregistre le questionnaire avec le plan qu'il a généré : il n'est cherché que si un plan existe.
  // Les réponses du serveur ne remplacent jamais des réponses locales déjà données (ex. génération échouée plus tôt) :
  // elles ne servent qu'à un appareil sans réponses (reconnexion, nouveau téléphone, réinstallation).
  // Le prénom, inconnu du serveur et pris du compte, n'est pas compté. Une erreur ou un 404 (plan généré avant
  // l'enregistrement du questionnaire) laissent les réponses locales telles quelles et ne bloquent pas l'affichage du plan.
  Future<void> _restoreAnswers(String userId) async {
    final local = await _repository.getAnswers();
    if (local.answeredStepsCount(withPrenom: false) > 0) return;
    final restored = await _actionPlanRepository.fetchQuestionnaire(userId, local);
    if (restored != null) await _repository.saveAnswers(restored);
  }

  Future<void> _complete(Store<AppState> store, OnboardingQuestionnaireAnswers answers) async {
    final tracker = OnboardingQuestionnaireTracker(isUpdate: await _repository.hasEverFinished());
    await _repository.saveAnswers(answers);
    _persistRechercheCriteres(store, answers);
    // Mode démo : quelles que soient les réponses, étapes passées comprises, la démo rend son plan.
    final demo = store.state.demoState;
    if (answers.canGenerateActionPlan || demo) {
      final userId = store.state.userId();
      if (userId == null) {
        store.dispatch(ActionPlanLoadingAction());
        store.dispatch(ActionPlanFailureAction());
        tracker.trackGenerationOutcome(OnboardingQuestionnaireGenerationOutcome.echec);
      } else {
        store.dispatch(ActionPlanLoadingAction());
        final publisher = ActionPlanPublisher(store, _helpRepository);
        final plan = await _actionPlanRepository.generate(
          userId,
          demo ? answersForDemoGeneration(answers) : answers,
          keepLocalProgress: store.state.isInviteLoginMode(),
        );
        if (plan != null) {
          await publisher.publish(plan);
          if (!publisher.isCurrent) return;
          tracker.trackGenerationOutcome(
            plan.objectives.isEmpty
                ? OnboardingQuestionnaireGenerationOutcome.planVide
                : OnboardingQuestionnaireGenerationOutcome.planGenere,
            objectivesCount: plan.objectives.length,
          );
        } else {
          store.dispatch(ActionPlanFailureAction());
          tracker.trackGenerationOutcome(OnboardingQuestionnaireGenerationOutcome.echec);
        }
      }

      await _repository.setFinished(true);
      // Mode démo : sans situation, ou sans objectif ni frein, le questionnaire saute l'écran de génération, qui
      // d'habitude le referme.
      if (!answers.canGenerateActionPlan) {
        store.dispatch(OnboardingQuestionnaireSuccessAction(finished: true, everFinished: true, answers: answers));
      }
    } else {
      tracker.trackGenerationOutcome(OnboardingQuestionnaireGenerationOutcome.impossible);
      store.dispatch(ActionPlanEmptyAction());
      await _repository.setFinished(true);

      store.dispatch(OnboardingQuestionnaireSuccessAction(finished: true, everFinished: true, answers: answers));
    }
  }

  void _persistRechercheCriteres(Store<AppState> store, OnboardingQuestionnaireAnswers answers) {
    final criteres = CriteresRechercheUtilisateur.fromOnboardingAnswers(answers);
    if (!criteres.hasAny) return;
    store.dispatch(CriteresRecherchePersistWriteAction(criteres));
  }

  Future<void> _resume(Store<AppState> store) async {
    final answers = await _getAnswers(store);
    await _repository.setFinished(false);
    final everFinished = await _repository.hasEverFinished();
    store.dispatch(
      OnboardingQuestionnaireSuccessAction(
        finished: false,
        everFinished: everFinished,
        resumedFromApp: true,
        answers: answers,
      ),
    );
  }

  // Le questionnaire rouvert depuis l'app est refermé : l'état « terminé » d'avant la reprise est rétabli, les réponses sont conservées.
  Future<void> _closeResumed(Store<AppState> store) async {
    final answers = await _getAnswers(store);
    await _repository.setFinished(true);
    final everFinished = await _repository.hasEverFinished();
    store.dispatch(OnboardingQuestionnaireSuccessAction(finished: true, everFinished: everFinished, answers: answers));
  }
}
