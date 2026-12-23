import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/comptage_des_heures.dart';

sealed class ComptageDesHeuresState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ComptageDesHeuresNotInitializedState extends ComptageDesHeuresState {}

class ComptageDesHeuresFailureState extends ComptageDesHeuresState {}

class ComptageDesHeuresSuccessState extends ComptageDesHeuresState {
  final ComptageDesHeures comptageDesHeures;
  final int heuresEnCoursDeCalcul;

  final String semaine;

  ComptageDesHeuresSuccessState({required this.comptageDesHeures, this.heuresEnCoursDeCalcul = 0, String? semaine})
    : semaine = semaine ?? semaineCompteur(clock.now());

  bool get isCurrentWeek => semaine == semaineCompteur(clock.now());

  ComptageDesHeuresSuccessState copyWith({ComptageDesHeures? comptageDesHeures, int? heuresEnCoursDeCalcul}) {
    return ComptageDesHeuresSuccessState(
      semaine: semaine,
      comptageDesHeures: comptageDesHeures ?? this.comptageDesHeures,
      heuresEnCoursDeCalcul: heuresEnCoursDeCalcul ?? this.heuresEnCoursDeCalcul,
    );
  }

  @override
  List<Object?> get props => [comptageDesHeures, heuresEnCoursDeCalcul, semaine];
}
