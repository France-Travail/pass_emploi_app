import 'package:pass_emploi_app/features/accueil/accueil_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/changement_profil/changement_profil_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/changement_profil_repository.dart';
import 'package:redux/redux.dart';

class ChangementProfilMiddleware extends MiddlewareClass<AppState> {
  final ChangementProfilRepository _repository;

  ChangementProfilMiddleware(this._repository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    next(action);

    if (action is ProfilModifieAction) {
      // Menu et onglets suivent l'utilisateur du store, déjà mis à jour par le
      // reducer : il reste à recharger ce que l'API calcule à partir du profil.
      store.dispatch(AccueilRequestAction(forceRefresh: true));
      store.dispatch(ActionPlanRequestAction());

      final changement = ChangementProfil.entre(action.accompagnementAvant, action.accompagnement);
      if (changement == null) return;
      await _repository.save(changement);
      store.dispatch(ChangementProfilAAnnoncerAction(changement));
    } else if (action is LoginSuccessAction) {
      final changement = await _repository.get();
      if (changement != null) store.dispatch(ChangementProfilAAnnoncerAction(changement));
    } else if (action is ChangementProfilVuAction) {
      await _repository.delete();
    } else if (action is RequestLogoutAction) {
      await _repository.delete();
    }
  }
}
