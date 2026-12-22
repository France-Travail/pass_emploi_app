import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';

sealed class OrientationExplorationState extends Equatable {
  @override
  List<Object?> get props => [];
}

class OrientationExplorationNotInitializedState extends OrientationExplorationState {}

class OrientationExplorationLoadingState extends OrientationExplorationState {}

class OrientationExplorationFailureState extends OrientationExplorationState {}

class OrientationExplorationSuccessState extends OrientationExplorationState {
  final ExplorationOrientation exploration;
  final int indexCourant;

  OrientationExplorationSuccessState(this.exploration, {this.indexCourant = 0});

  PropositionMetier? get propositionCourante => exploration.propositions.elementAtOrNull(indexCourant);

  bool get isTerminee => indexCourant >= exploration.propositions.length;

  @override
  List<Object?> get props => [exploration, indexCourant];
}
