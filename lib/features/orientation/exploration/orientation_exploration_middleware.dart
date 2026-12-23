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
  Future<void>? _sendInProgress;

  OrientationExplorationMiddleware(this._repository, this._crashlytics);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final before = store.state.orientationExplorationState;
    next(action);

    switch (action) {
      case RequestLogoutAction() || RepriseCompteInviteSuccessAction():
        _pendingDecisions.clear();
      case OrientationExplorationRequestAction():
        await _create(store, action.codesCentreInteret);
      case OrientationExplorationDecisionAction():
        _enqueue(store, before, action);
        await _send();
      case OrientationExplorationExitAction():
        await _sendInProgress;
        await _send();
        if (_pendingDecisions.isNotEmpty) {
          _crashlytics.recordNonNetworkException(UnsentOrientationDecisionsException(_pendingDecisions.length));
          _pendingDecisions.clear();
        }
    }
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
    _pendingDecisions.add(
      _PendingDecision(
        userId: userId,
        idExploration: before.exploration.id,
        idProposition: action.idProposition,
        decision: action.decision,
      ),
    );
  }

  Future<void> _send() => _sendInProgress ??= _sendInOrder().whenComplete(() => _sendInProgress = null);

  // Une décision à rejouer reste en tête de file : elle repart, avant les suivantes, à la décision d'après. Une décision
  // refusée par l'API (4xx) sort de la file : la rejouer échouerait toujours et bloquerait les suivantes.
  Future<void> _sendInOrder() async {
    while (_pendingDecisions.isNotEmpty) {
      final decision = _pendingDecisions.first;
      final response = await _repository.decide(
        decision.userId,
        idExploration: decision.idExploration,
        idProposition: decision.idProposition,
        decision: decision.decision,
      );
      if (response.delivery == DecisionDelivery.toRetry) return;
      _pendingDecisions.remove(decision);
    }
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
