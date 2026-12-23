import 'package:clock/clock.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_actions.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/features/mon_suivi/mon_suivi_actions.dart';
import 'package:pass_emploi_app/models/comptage_des_heures.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/comptage_des_heures_repository.dart';
import 'package:redux/redux.dart';

class ComptageDesHeuresMiddleware extends MiddlewareClass<AppState> {
  final ComptageDesHeuresRepository _repository;

  int _lastRequest = 0;

  ComptageDesHeuresMiddleware(this._repository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    next(action);
    final session = store.state.loginState;
    final userId = store.state.userId();
    if (userId == null) return;
    if (!store.state.isMiloLoginMode()) return;
    if (action is ComptageDesHeuresRequestAction || _shouldLoadWithMonSuivi(store, action)) {
      final current = store.state.comptageDesHeuresState;
      if (current is ComptageDesHeuresSuccessState && !current.isCurrentWeek) {
        store.dispatch(ComptageDesHeuresLoadingAction());
      }
      final request = ++_lastRequest;
      final semaine = semaineCompteur(clock.now());
      final result = await _repository.get(userId: userId);
      if (request != _lastRequest || !identical(store.state.loginState, session)) return;
      if (result != null && semaine == semaineCompteur(clock.now())) {
        store.dispatch(ComptageDesHeuresSuccessAction(result));
      } else {
        store.dispatch(ComptageDesHeuresFailureAction());
      }
    }
  }

  // L’API garde le comptage 5 h en cache, mais les totaux repartent à zéro le lundi.
  bool _shouldLoadWithMonSuivi(Store<AppState> store, dynamic action) {
    final state = store.state.comptageDesHeuresState;
    return action is MonSuiviSuccessAction &&
        action.period.isCurrent &&
        action.monSuivi.peutVoirLeComptageDesHeures &&
        (state is! ComptageDesHeuresSuccessState || !state.isCurrentWeek);
  }
}
