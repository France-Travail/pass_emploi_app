import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:redux/redux.dart';

/// Une publication reste liée au profil qui a lancé l'opération, même après une attente réseau.
class ActionPlanPublisher {
  final Store<AppState> _store;
  final ActionPlanHelpRepository _helpRepository;
  final User? _owner;

  ActionPlanPublisher(this._store, this._helpRepository) : _owner = _store.state.user();

  bool get _isCej => _store.state.configurationState.getBrand().isCej;

  bool get isCurrent => !_isCej || _store.state.user() == _owner;

  Future<void> publish(ActionPlan plan) async {
    if (!isCurrent) return;
    final owner = _owner;
    var showHelp = false;
    if (_isCej && owner != null && plan.objectives.isNotEmpty) {
      showHelp = await _helpRepository.shouldShowHelp(owner, checked: plan.doneActionIds.isNotEmpty);
      if (!isCurrent) return;
    }
    _store.dispatch(ActionPlanSuccessAction(plan, showHelp: showHelp));
  }
}
