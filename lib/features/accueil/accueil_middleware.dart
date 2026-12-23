import 'package:pass_emploi_app/features/accueil/accueil_actions.dart';
import 'package:pass_emploi_app/features/accueil/accueil_rappel.dart';
import 'package:pass_emploi_app/features/accueil/accueil_state.dart';
import 'package:pass_emploi_app/features/alerte/create/alerte_create_actions.dart';
import 'package:pass_emploi_app/features/alerte/delete/alerte_delete_actions.dart';
import 'package:pass_emploi_app/features/auto_desinscription/auto_desinscription_actions.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_actions.dart';
import 'package:pass_emploi_app/features/campagne/campagne_actions.dart';
import 'package:pass_emploi_app/features/demarche/create/create_demarche_actions.dart';
import 'package:pass_emploi_app/features/demarche/update/update_demarche_actions.dart';
import 'package:pass_emploi_app/features/favori/update/favori_update_actions.dart';
import 'package:pass_emploi_app/features/fonctionnalites/fonctionnalites_actions.dart';
import 'package:pass_emploi_app/features/push_notification/register/register_push_notification_token_actions.dart';
import 'package:pass_emploi_app/features/suggestions_recherche/traiter/traiter_suggestion_recherche_actions.dart';
import 'package:pass_emploi_app/features/user_action/create/pending/user_action_create_pending_actions.dart';
import 'package:pass_emploi_app/features/user_action/create/user_action_create_actions.dart';
import 'package:pass_emploi_app/features/user_action/delete/user_action_delete_actions.dart';
import 'package:pass_emploi_app/features/user_action/update/user_action_update_actions.dart';
import 'package:pass_emploi_app/models/accueil/accueil.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/accueil_repository.dart';
import 'package:redux/redux.dart';

class AccueilMiddleware extends MiddlewareClass<AppState> {
  final AccueilRepository _repository;
  int _requestId = 0;

  AccueilMiddleware(this._repository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final before = store.state;
    next(action);
    if (action is FonctionnalitesSuccessAction && before.isFonctionnalitesResolved()) {
      if (before.hasPlanAction() && !store.state.hasPlanAction()) {
        store.dispatch(AccueilRequestAction(forceRefresh: true));
      } else if (!before.hasPlanAction() && canShowRappel(store.state)) {
        store.dispatch(AccueilRappelRequestAction());
      }
    }

    final user = store.state.user();
    if (user == null) return;
    if (user.loginMode.isInvite()) return;

    final rappel = canShowRappel(store.state);
    if (!_needFetchingAccueil(before, action, rappel: rappel)) return;

    final silent = action is ConfigureApplicationOnForegroundAction;
    final requestId = ++_requestId;
    if (!silent) store.dispatch(AccueilLoadingAction());
    final initial = store.state.accueilState;
    final result = await getAccueil(user, rappel: rappel);
    if (requestId != _requestId || !identical(initial, store.state.accueilState)) return;
    if (!identical(before.loginState, store.state.loginState)) return;
    if (silent && result == null && initial is AccueilSuccessState) return;
    store.dispatch(result != null ? AccueilSuccessAction(result) : AccueilFailureAction());
    if (!rappel) store.dispatch(CampagneFetchedAction(result?.campagne));
  }

  Future<Accueil?> getAccueil(User user, {required bool rappel}) {
    if (user.loginMode.isPe()) {
      return _repository.getAccueilPoleEmploi(user.id, DateTime.now(), bypassCache: rappel);
    }
    return _repository.getAccueilMissionLocale(user.id, DateTime.now(), bypassCache: rappel);
  }
}

bool _needFetchingAccueil(AppState before, dynamic action, {required bool rappel}) {
  if (action is ConfigureApplicationOnForegroundAction) {
    final state = before.accueilState;
    return rappel && (state is AccueilSuccessState || state is AccueilFailureState);
  }

  if (action is AccueilRappelRequestAction ||
      action is AutoInscriptionSuccessAction ||
      action is AutoDesinscriptionSuccessAction) {
    return rappel;
  }

  return action is AccueilRequestAction ||
      action is UserActionCreateSuccessAction ||
      action is UserActionDeleteSuccessAction ||
      action is UserActionUpdateSuccessAction ||
      action is CreateDemarcheSuccessAction ||
      action is UpdateDemarcheSuccessAction ||
      action is FavoriUpdateSuccessAction ||
      action is AlerteCreateSuccessAction ||
      action is AlerteDeleteSuccessAction ||
      action is AccepterSuggestionRechercheSuccessAction ||
      action is RefuserSuggestionRechercheSuccessAction ||
      _newUserActionsCreated(before, action);
}

bool _newUserActionsCreated(AppState before, dynamic action) {
  if (action is! UserActionCreatePendingAction) return false;
  return action.pendingCreationsCount < before.userActionCreatePendingState.getPendingCreationsCount();
}
