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
  final List<_DecisionEnAttente> _decisionsEnAttente = [];
  Future<void>? _envoiEnCours;

  OrientationExplorationMiddleware(this._repository, this._crashlytics);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final before = store.state.orientationExplorationState;
    next(action);

    switch (action) {
      case RequestLogoutAction() || RepriseCompteInviteSuccessAction():
        _decisionsEnAttente.clear();
      case OrientationExplorationRequestAction():
        await _create(store, action.codesCentreInteret);
      case OrientationExplorationDecisionAction():
        _mettreEnAttente(store, before, action);
        await _envoyer();
      case OrientationExplorationExitAction():
        await _envoiEnCours;
        await _envoyer();
        if (_decisionsEnAttente.isNotEmpty) {
          _crashlytics.recordNonNetworkException(DecisionsOrientationNonEnvoyeesException(_decisionsEnAttente.length));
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

  void _mettreEnAttente(
    Store<AppState> store,
    OrientationExplorationState before,
    OrientationExplorationDecisionAction action,
  ) {
    final userId = store.state.userId();
    if (userId == null || before is! OrientationExplorationSuccessState) return;
    if (before.propositionCourante?.id != action.idProposition) return;
    _decisionsEnAttente.add(
      _DecisionEnAttente(
        userId: userId,
        idExploration: before.exploration.id,
        idProposition: action.idProposition,
        decision: action.decision,
      ),
    );
  }

  Future<void> _envoyer() => _envoiEnCours ??= _envoyerDansLOrdre().whenComplete(() => _envoiEnCours = null);

  // Une décision en échec reste en tête de file : elle est rejouée, avant les suivantes, à la décision d'après.
  Future<void> _envoyerDansLOrdre() async {
    while (_decisionsEnAttente.isNotEmpty) {
      final decision = _decisionsEnAttente.first;
      final sent = await _repository.decide(
        decision.userId,
        idExploration: decision.idExploration,
        idProposition: decision.idProposition,
        decision: decision.decision,
      );
      if (!sent) return;
      _decisionsEnAttente.remove(decision);
    }
  }
}

class _DecisionEnAttente {
  final String userId;
  final String idExploration;
  final String idProposition;
  final DecisionProposition decision;

  _DecisionEnAttente({
    required this.userId,
    required this.idExploration,
    required this.idProposition,
    required this.decision,
  });
}

class DecisionsOrientationNonEnvoyeesException implements Exception {
  final int count;

  DecisionsOrientationNonEnvoyeesException(this.count);

  @override
  String toString() => "$count orientation decision(s) not sent when leaving the exploration";
}
