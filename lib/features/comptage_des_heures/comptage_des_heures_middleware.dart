import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_actions.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/features/mon_suivi/mon_suivi_actions.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/comptage_des_heures_repository.dart';
import 'package:redux/redux.dart';

class ComptageDesHeuresMiddleware extends MiddlewareClass<AppState> {
  final ComptageDesHeuresRepository _repository;

  ComptageDesHeuresMiddleware(this._repository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    next(action);
    final session = store.state.loginState;
    final userId = store.state.userId();
    if (userId == null) return;
    if (!store.state.isMiloLoginMode()) return;
    if (action is ComptageDesHeuresRequestAction || _shouldLoadWithMonSuivi(store, action)) {
      final result = await _repository.get(userId: userId);
      if (!identical(store.state.loginState, session)) return;
      if (result != null) {
        store.dispatch(ComptageDesHeuresSuccessAction(result));
      } else {
        store.dispatch(ComptageDesHeuresFailureAction());
      }
    }
  }

  // Une seule fois par session : l'API garde le comptage 5 h en cache, le rappeler renverrait la même valeur.
  bool _shouldLoadWithMonSuivi(Store<AppState> store, dynamic action) {
    return action is MonSuiviSuccessAction &&
        action.period.isCurrent &&
        action.monSuivi.peutVoirLeComptageDesHeures &&
        store.state.comptageDesHeuresState is! ComptageDesHeuresSuccessState;
  }
}
