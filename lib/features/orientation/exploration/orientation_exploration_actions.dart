import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

class OrientationExplorationRequestAction {
  final List<String> codesCentreInteret;

  OrientationExplorationRequestAction(this.codesCentreInteret);
}

class OrientationExplorationLoadingAction {}

class OrientationExplorationSuccessAction {
  final OrientationExploration exploration;

  OrientationExplorationSuccessAction(this.exploration);
}

class OrientationExplorationFailureAction {}

class OrientationExplorationDecisionAction {
  final String idProposition;
  final DecisionProposition decision;

  OrientationExplorationDecisionAction(this.idProposition, this.decision);
}

class OrientationExplorationResultatAction {
  final List<PropositionMetier> metiers;

  OrientationExplorationResultatAction(this.metiers);
}

class OrientationExplorationResultatFailureAction {}

class OrientationExplorationResendAction {}

class OrientationExplorationExitAction {}
