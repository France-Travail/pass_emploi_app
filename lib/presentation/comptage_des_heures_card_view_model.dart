import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_actions.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';
import 'package:redux/redux.dart';

const objectifHeures = 15;

class ComptageDesHeuresCardViewModel extends Equatable {
  final DisplayState displayState;
  final String title;
  final double pourcentageHeuresValidees;
  final double pourcentageHeuresDeclarees;
  final String heuresDeclarees;
  final String heuresValidees;
  final String dateDerniereMiseAJour;
  final String? heuresEnCoursDeCalcul;
  final void Function() retry;

  final String? profilCompteur;
  final String? semaine;
  final double nbHeuresDeclarees;
  final double nbHeuresValidees;

  /// « Objectif 15h · Actualisé il y a 5 min ».
  final String mention;

  /// « 2 activités en cours de calcul », sans la phrase sur la prochaine actualisation.
  final String? heuresEnCoursDeCalculCourt;
  final bool modeDemo;

  ComptageDesHeuresCardViewModel._({
    required this.displayState,
    required this.title,
    required this.pourcentageHeuresValidees,
    required this.pourcentageHeuresDeclarees,
    required this.heuresDeclarees,
    required this.heuresValidees,
    required this.dateDerniereMiseAJour,
    required this.heuresEnCoursDeCalcul,
    required this.retry,
    this.nbHeuresDeclarees = 0,
    this.nbHeuresValidees = 0,
    this.mention = "",
    this.heuresEnCoursDeCalculCourt,
    this.modeDemo = false,
    this.profilCompteur,
    this.semaine,
  });

  factory ComptageDesHeuresCardViewModel.empty(DisplayState displayState, void Function() retry) {
    return ComptageDesHeuresCardViewModel._(
      displayState: displayState,
      title: "",
      pourcentageHeuresValidees: 0,
      pourcentageHeuresDeclarees: 0,
      heuresDeclarees: "",
      heuresValidees: "",
      dateDerniereMiseAJour: "",
      heuresEnCoursDeCalcul: null,
      retry: retry,
    );
  }

  factory ComptageDesHeuresCardViewModel.create(Store<AppState> store) {
    final state = store.state.comptageDesHeuresState;
    final displayState = _displayState(state);

    void retry() => store.dispatch(ComptageDesHeuresRequestAction());
    if (state is! ComptageDesHeuresSuccessState) {
      return ComptageDesHeuresCardViewModel.empty(displayState, retry);
    }

    if (!state.isCurrentWeek) return ComptageDesHeuresCardViewModel.empty(DisplayState.FAILURE, retry);
    final heures = state.comptageDesHeures;
    final actualisation = Strings.updatedAgo(heures.dateDerniereMiseAJour.timeAgo());
    return ComptageDesHeuresCardViewModel._(
      displayState: displayState,
      title: _title(heures.nbHeuresDeclarees),
      pourcentageHeuresValidees: min(heures.nbHeuresValidees / objectifHeures, 1),
      pourcentageHeuresDeclarees: min(heures.nbHeuresDeclarees / objectifHeures, 1),
      heuresDeclarees: heures.nbHeuresDeclarees.toInt().toString(),
      heuresValidees: heures.nbHeuresValidees.toInt().toString(),
      dateDerniereMiseAJour: actualisation,
      heuresEnCoursDeCalcul: _heuresEnCoursDeCalcul(state),
      retry: retry,
      nbHeuresDeclarees: heures.nbHeuresDeclarees,
      nbHeuresValidees: heures.nbHeuresValidees,
      mention: Strings.compteurMention(objectifHeures, actualisation),
      heuresEnCoursDeCalculCourt: switch (state.heuresEnCoursDeCalcul) {
        0 => null,
        final nombre => Strings.compteurCalcul(nombre),
      },
      modeDemo: store.state.demoState,
      semaine: state.semaine,
      profilCompteur: store.state.isMiloLoginMode() && store.state.accompagnement() == Accompagnement.cej
          ? store.state.userId()
          : null,
    );
  }

  @override
  List<Object?> get props => [
    displayState,
    profilCompteur,
    semaine,
    title,
    pourcentageHeuresValidees,
    pourcentageHeuresDeclarees,
    heuresDeclarees,
    heuresValidees,
    dateDerniereMiseAJour,
    heuresEnCoursDeCalcul,
    nbHeuresDeclarees,
    nbHeuresValidees,
    mention,
    heuresEnCoursDeCalculCourt,
    modeDemo,
  ];
}

DisplayState _displayState(ComptageDesHeuresState comptageDesHeuresState) {
  return switch (comptageDesHeuresState) {
    ComptageDesHeuresNotInitializedState() => DisplayState.LOADING,
    ComptageDesHeuresFailureState() => DisplayState.FAILURE,
    ComptageDesHeuresSuccessState() => DisplayState.CONTENT,
  };
}

String _title(double heuresDeclarees) {
  if (heuresDeclarees < 5) {
    return Strings.comptageDesHeures0To5;
  }

  if (heuresDeclarees < 10) {
    return Strings.comptageDesHeures5To10;
  }

  if (heuresDeclarees < objectifHeures) {
    return Strings.comptageDesHeures10To15;
  }

  if (heuresDeclarees == objectifHeures) {
    return Strings.comptageDesHeures15;
  }

  return Strings.comptageDesHeures15Plus;
}

String? _heuresEnCoursDeCalcul(ComptageDesHeuresState comptageDesHeuresState) {
  if (comptageDesHeuresState is! ComptageDesHeuresSuccessState) {
    return null;
  }
  final heuresEnCoursDeCalcul = comptageDesHeuresState.heuresEnCoursDeCalcul;
  if (heuresEnCoursDeCalcul == 0) {
    return null;
  }
  return Strings.comptageDesHeuresEnCoursDeCalcul(heuresEnCoursDeCalcul);
}
