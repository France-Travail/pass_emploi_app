import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';

class OrientationExplorationRequestAction {
  final List<String> codesCentreInteret;

  OrientationExplorationRequestAction(this.codesCentreInteret);
}

class OrientationExplorationLoadingAction {}

class OrientationExplorationSuccessAction {
  final ExplorationOrientation exploration;

  OrientationExplorationSuccessAction(this.exploration);
}

class OrientationExplorationFailureAction {}

class OrientationExplorationDecisionAction {
  final String idProposition;
  final DecisionProposition decision;

  OrientationExplorationDecisionAction(this.idProposition, this.decision);
}

class OrientationExplorationExitAction {}
