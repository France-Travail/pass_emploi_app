import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

sealed class OrientationExplorationState extends Equatable {
  @override
  List<Object?> get props => [];
}

class OrientationExplorationNotInitializedState extends OrientationExplorationState {}

class OrientationExplorationLoadingState extends OrientationExplorationState {}

class OrientationExplorationFailureState extends OrientationExplorationState {}

class OrientationExplorationSuccessState extends OrientationExplorationState {
  final OrientationExploration exploration;
  final int indexCourant;
  final List<PropositionMetier>? metiersRetenus;
  final bool resultatEnEchec;

  OrientationExplorationSuccessState(
    this.exploration, {
    this.indexCourant = 0,
    this.metiersRetenus,
    this.resultatEnEchec = false,
  });

  PropositionMetier? get propositionCourante => exploration.propositions.elementAtOrNull(indexCourant);

  bool get isTerminee => indexCourant >= exploration.propositions.length;

  @override
  List<Object?> get props => [exploration, indexCourant, metiersRetenus, resultatEnEchec];
}
