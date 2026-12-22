import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:redux/redux.dart';

/// Une publication reste liée au profil qui a lancé l'opération, même après une attente réseau.
class ActionPlanPublisher {
  final Store<AppState> _store;
  final ActionPlanHelpRepository _helpRepository;
  final LoginState _session;

  ActionPlanPublisher(this._store, this._helpRepository) : _session = _store.state.loginState;

  bool get _isCej => _store.state.configurationState.getBrand().isCej;

  bool get isCurrent => !_isCej || identical(_store.state.loginState, _session);

  Future<void> publish(ActionPlan plan) async {
    if (!isCurrent) return;
    final owner = _store.state.user();
    var showHelp = false;
    if (_isCej && owner != null && plan.objectives.isNotEmpty) {
      showHelp = await _helpRepository.shouldShowHelp(owner, checked: plan.doneActionIds.isNotEmpty);
      if (!isCurrent) return;
    }
    _store.dispatch(ActionPlanSuccessAction(plan, showHelp: showHelp));
  }
}
