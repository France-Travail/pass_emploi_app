import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

class OrientationExplorationViewModel extends Equatable {
  final DisplayState displayState;
  final List<OrientationMetierViewModel> metiers;
  final int indexCourant;
  final void Function() retry;
  final void Function(String idProposition, DecisionProposition decision) decide;

  const OrientationExplorationViewModel({
    required this.displayState,
    required this.metiers,
    required this.indexCourant,
    required this.retry,
    required this.decide,
  });

  factory OrientationExplorationViewModel.create(Store<AppState> store, List<String> codesCentreInteret) {
    final state = store.state.orientationExplorationState;
    return OrientationExplorationViewModel(
      displayState: switch (state) {
        OrientationExplorationSuccessState() => DisplayState.CONTENT,
        OrientationExplorationFailureState() => DisplayState.FAILURE,
        OrientationExplorationLoadingState() || OrientationExplorationNotInitializedState() => DisplayState.LOADING,
      },
      metiers: state is OrientationExplorationSuccessState
          ? state.exploration.propositions.indexed
                .map((element) => OrientationMetierViewModel.from(element.$2, numero: element.$1 + 1))
                .toList()
          : const [],
      indexCourant: state is OrientationExplorationSuccessState ? state.indexCourant : 0,
      retry: () => store.dispatch(OrientationExplorationRequestAction(codesCentreInteret)),
      decide: (idProposition, decision) =>
          store.dispatch(OrientationExplorationDecisionAction(idProposition, decision)),
    );
  }

  OrientationMetierViewModel? get courant => metiers.elementAtOrNull(indexCourant);

  OrientationMetierViewModel? get suivant => metiers.elementAtOrNull(indexCourant + 1);

  bool get isTerminee => displayState == DisplayState.CONTENT && indexCourant >= metiers.length;

  String get compteur => Strings.orientationCompteur(indexCourant + 1, metiers.length);

  @override
  List<Object?> get props => [displayState, metiers, indexCourant];
}

class OrientationMetierViewModel extends Equatable {
  static const _nombreActivitesSurLaCarte = 3;
  static const _nombreChipsSurLaCarte = 2;
  static const _categoriesDesChips = [
    CategorieContexteTravail.horaireEtDureeTravail,
    CategorieContexteTravail.conditionsTravail,
  ];

  final String idProposition;
  final int numero;
  final String codeRome;
  final String libelle;
  final List<String> raisons;
  final String? accroche;
  final List<String> activites;
  final List<String> contextes;
  final List<String> lieux;
  final String? accesEmploi;
  final String? lienMetierScope;

  const OrientationMetierViewModel({
    required this.idProposition,
    required this.numero,
    required this.codeRome,
    required this.libelle,
    required this.raisons,
    required this.accroche,
    required this.activites,
    required this.contextes,
    required this.lieux,
    required this.accesEmploi,
    required this.lienMetierScope,
  });

  factory OrientationMetierViewModel.from(PropositionMetier proposition, {required int numero}) {
    // Une fiche ROME commence par une phrase d'accroche, suivie d'une activité par ligne.
    final lignes = proposition.definition
        .split("\n")
        .map((ligne) => ligne.trim())
        .where((ligne) => ligne.isNotEmpty)
        .toList();
    final avecAccroche = lignes.length > 1;
    final accesEmploi = proposition.accesEmploi?.trim();
    return OrientationMetierViewModel(
      idProposition: proposition.id,
      numero: numero,
      codeRome: proposition.codeRome,
      libelle: proposition.libelle,
      raisons: proposition.raisons.map((raison) => raison.libelle).toList(),
      accroche: avecAccroche ? lignes.first : null,
      activites: avecAccroche ? lignes.sublist(1) : lignes,
      contextes: [
        for (final categorie in _categoriesDesChips)
          ...proposition.contextesTravail
              .where((contexte) => contexte.categorie == categorie)
              .map((contexte) => contexte.libelle),
      ],
      lieux: proposition.contextesTravail
          .where((contexte) => contexte.categorie == CategorieContexteTravail.typeStructureAccueil)
          .map((contexte) => contexte.libelle)
          .toList(),
      accesEmploi: accesEmploi == null || accesEmploi.isEmpty ? null : accesEmploi,
      lienMetierScope: proposition.lienMetierScope,
    );
  }

  List<String> get chipsCarte => contextes.take(_nombreChipsSurLaCarte).toList();

  List<String> get activitesCarte => activites.take(_nombreActivitesSurLaCarte).toList();

  @override
  List<Object?> get props => [
    idProposition,
    numero,
    codeRome,
    libelle,
    raisons,
    accroche,
    activites,
    contextes,
    lieux,
    accesEmploi,
    lienMetierScope,
  ];
}
