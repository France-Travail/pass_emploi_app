import 'package:pass_emploi_app/crashlytics/crashlytics.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_exploration_repository.dart';
import 'package:redux/redux.dart';

class OrientationExplorationMiddleware extends MiddlewareClass<AppState> {
  final OrientationExplorationRepository _repository;
  final Crashlytics _crashlytics;
  final List<_PendingDecision> _pendingDecisions = [];
  _PendingDecision? _lastDecision;
  Future<void>? _sendInProgress;

  OrientationExplorationMiddleware(this._repository, this._crashlytics);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final before = store.state.orientationExplorationState;
    next(action);

    switch (action) {
      case RequestLogoutAction() || RepriseCompteInviteSuccessAction():
        _pendingDecisions.clear();
        _lastDecision = null;
      case OrientationExplorationRequestAction():
        await _create(store, action.codesCentreInteret);
      case OrientationExplorationDecisionAction():
        _enqueue(store, before, action);
        await _send(store);
      case OrientationExplorationResendAction():
        _requeueLastDecision(store);
        await _send(store);
      case OrientationExplorationExitAction():
        final idExploration = before is OrientationExplorationSuccessState ? before.exploration.id : null;
        await _sendInProgress;
        await _send(store);
        _abandonDecisionsOf(idExploration);
        await _send(store);
    }
  }

  void _abandonDecisionsOf(String? idExploration) {
    final countBefore = _pendingDecisions.length;
    _pendingDecisions.removeWhere((decision) => decision.idExploration == idExploration);
    final unsentCount = countBefore - _pendingDecisions.length;
    if (unsentCount > 0) _crashlytics.recordNonNetworkException(UnsentOrientationDecisionsException(unsentCount));
    if (_lastDecision?.idExploration == idExploration) _lastDecision = null;
  }

  Future<void> _create(Store<AppState> store, List<String> codesCentreInteret) async {
    final userId = store.state.userId();
    if (userId == null) {
      store.dispatch(OrientationExplorationFailureAction());
      return;
    }
    store.dispatch(OrientationExplorationLoadingAction());
    final session = store.state.loginState;
    final exploration = await _repository.create(userId, codesCentreInteret);
    if (!identical(store.state.loginState, session)) return;
    if (exploration == null) {
      store.dispatch(OrientationExplorationFailureAction());
    } else {
      store.dispatch(OrientationExplorationSuccessAction(exploration));
    }
  }

  void _enqueue(
    Store<AppState> store,
    OrientationExplorationState before,
    OrientationExplorationDecisionAction action,
  ) {
    final userId = store.state.userId();
    if (userId == null || before is! OrientationExplorationSuccessState) return;
    if (before.propositionCourante?.id != action.idProposition) return;
    final decision = _PendingDecision(
      userId: userId,
      idExploration: before.exploration.id,
      idProposition: action.idProposition,
      decision: action.decision,
    );
    _pendingDecisions.add(decision);
    _lastDecision = decision;
  }

  // L'API rejoue sans effet une décision identique et renvoie le même résultat.
  void _requeueLastDecision(Store<AppState> store) {
    final lastDecision = _lastDecision;
    if (lastDecision == null || _pendingDecisions.isNotEmpty) return;
    if (_terminatedExploration(store)?.exploration.id != lastDecision.idExploration) return;
    _pendingDecisions.add(lastDecision);
  }

  Future<void> _send(Store<AppState> store) {
    return _sendInProgress ??= _sendInOrder(store).whenComplete(() => _sendInProgress = null);
  }

  // Une décision à rejouer reste en tête de file : elle repart, avant les suivantes, à la décision d'après. Une décision
  // refusée par l'API (4xx) sort de la file : la rejouer échouerait toujours et bloquerait les suivantes.
  Future<void> _sendInOrder(Store<AppState> store) async {
    while (_pendingDecisions.isNotEmpty) {
      final decision = _pendingDecisions.first;
      final session = store.state.loginState;
      final response = await _repository.decide(
        decision.userId,
        idExploration: decision.idExploration,
        idProposition: decision.idProposition,
        decision: decision.decision,
      );
      if (response.delivery == DecisionDelivery.toRetry) break;
      _pendingDecisions.remove(decision);
      final metiersRetenus = response.metiersRetenus;
      if (metiersRetenus == null || !identical(store.state.loginState, session)) continue;
      if (_terminatedExploration(store)?.exploration.id == decision.idExploration) {
        store.dispatch(OrientationExplorationResultatAction(metiersRetenus));
      }
    }
    _signalMissingResultat(store);
  }

  void _signalMissingResultat(Store<AppState> store) {
    final exploration = _terminatedExploration(store);
    if (exploration == null || exploration.metiersRetenus != null) return;
    if (exploration.exploration.id != _lastDecision?.idExploration) return;
    store.dispatch(OrientationExplorationResultatFailureAction());
  }

  OrientationExplorationSuccessState? _terminatedExploration(Store<AppState> store) {
    final state = store.state.orientationExplorationState;
    return state is OrientationExplorationSuccessState && state.isTerminee ? state : null;
  }
}

class _PendingDecision {
  final String userId;
  final String idExploration;
  final String idProposition;
  final DecisionProposition decision;

  _PendingDecision({
    required this.userId,
    required this.idExploration,
    required this.idProposition,
    required this.decision,
  });
}

class UnsentOrientationDecisionsException implements Exception {
  final int count;

  UnsentOrientationDecisionsException(this.count);

  @override
  String toString() => "$count orientation decision(s) not sent when leaving the exploration";
}
