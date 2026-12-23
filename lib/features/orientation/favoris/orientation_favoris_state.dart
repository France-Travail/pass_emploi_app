import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

sealed class OrientationFavorisState extends Equatable {
  @override
  List<Object?> get props => [];
}

class OrientationFavorisNotInitializedState extends OrientationFavorisState {}

class OrientationFavorisLoadingState extends OrientationFavorisState {}

class OrientationFavorisFailureState extends OrientationFavorisState {}

class OrientationFavorisSuccessState extends OrientationFavorisState {
  final List<PropositionMetier> metiers;
  final String? dernierRetire;
  final String? dernierRetraitRefuse;

  OrientationFavorisSuccessState(this.metiers, {this.dernierRetire, this.dernierRetraitRefuse});

  @override
  List<Object?> get props => [metiers, dernierRetire, dernierRetraitRefuse];
}
