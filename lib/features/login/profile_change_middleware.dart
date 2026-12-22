import 'package:pass_emploi_app/features/accueil/accueil_actions.dart';
import 'package:pass_emploi_app/features/accueil/accueil_rappel.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/communications/communications_actions.dart';
import 'package:pass_emploi_app/features/fonctionnalites/fonctionnalites_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/mon_suivi/mon_suivi_actions.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/profile_change_repository.dart';
import 'package:redux/redux.dart';

class ProfileChangeMiddleware extends MiddlewareClass<AppState> {
  final ProfileChangeRepository _repository;

  ProfileChangeMiddleware(this._repository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final before = store.state;
    next(action);
    final cej = store.state.configurationState.getBrand().isCej;

    if (action is UserProfileChangedAction && !identical(before.loginState, store.state.loginState)) {
      _refreshProfileData(store);
      if (!cej) return;
      if (store.state.showProfileChange) {
        await _repository.save(action.current);
      } else {
        await _repository.clear(action.current);
      }
    } else if (action is LoginSuccessAction && cej && action.user.loginMode == LoginMode.POLE_EMPLOI) {
      if (await _repository.hasPendingChange(action.user)) {
        store.dispatch(RestoreProfileChangeAction(action.user));
      }
    } else if (action is DismissProfileChangeAction && before.showProfileChange && !store.state.showProfileChange) {
      await _repository.clear(action.user);
    } else if (action is RequestLogoutAction && cej && action.reason == LogoutReason.accountSuppression) {
      final owner = before.user();
      if (owner != null) await _repository.clear(owner);
    }
  }

  void _refreshProfileData(Store<AppState> store) {
    store.dispatch(MonSuiviResetAction());
    if (store.state.hasMonSuivi()) store.dispatch(MonSuiviRequestAction(MonSuiviPeriod.current));
    store.dispatch(ActionPlanDeclarationResetAction());
    if (store.state.hasPlanAction()) {
      _invalidatePlan(store);
      if (canShowRappel(store.state)) {
        store.dispatch(AccueilRappelRequestAction());
      } else {
        store.dispatch(AccueilResetAction());
      }
      store.dispatch(CommunicationsRequestAction());
    } else {
      store.dispatch(AccueilRequestAction(forceRefresh: true));
    }
    store.dispatch(FonctionnalitesRefreshAction());
  }

  void _invalidatePlan(Store<AppState> store) {
    final questionnaire = store.state.onboardingQuestionnaireState;
    if (questionnaire is OnboardingQuestionnaireSuccessState && !questionnaire.finished) {
      if (store.state.actionPlanState is ActionPlanLoadingState) {
        store.dispatch(ActionPlanFailureAction());
      } else if (questionnaire.resumedFromApp) {
        store.dispatch(ActionPlanRefreshDeferredAction());
      }
      return;
    }
    store.dispatch(ActionPlanLoadingAction());
  }
}
