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
  final OrientationMetierViewModel? courant;
  final OrientationMetierViewModel? suivant;
  final int total;
  final int indexCourant;
  final FinExploration? finExploration;
  final void Function() retry;
  final void Function() resend;
  final bool Function(String idProposition, DecisionProposition decision) decide;

  const OrientationExplorationViewModel({
    required this.displayState,
    required this.courant,
    required this.suivant,
    required this.total,
    required this.indexCourant,
    required this.finExploration,
    required this.retry,
    required this.resend,
    required this.decide,
  });

  factory OrientationExplorationViewModel.create(Store<AppState> store, List<String> codesCentreInteret) {
    final state = store.state.orientationExplorationState;
    final success = state is OrientationExplorationSuccessState ? state : null;
    return OrientationExplorationViewModel(
      displayState: switch (state) {
        OrientationExplorationSuccessState() when state.exploration.propositions.isEmpty => DisplayState.EMPTY,
        OrientationExplorationSuccessState() => DisplayState.CONTENT,
        OrientationExplorationFailureState() => DisplayState.FAILURE,
        OrientationExplorationLoadingState() || OrientationExplorationNotInitializedState() => DisplayState.LOADING,
      },
      courant: _metierAt(success, success?.indexCourant),
      suivant: _metierAt(success, success == null ? null : success.indexCourant + 1),
      total: success?.exploration.propositions.length ?? 0,
      indexCourant: success?.indexCourant ?? 0,
      finExploration: _finExploration(success),
      retry: () => store.dispatch(OrientationExplorationRequestAction(codesCentreInteret)),
      resend: () => store.dispatch(OrientationExplorationResendAction()),
      decide: (idProposition, decision) {
        final current = store.state.orientationExplorationState;
        if (current is! OrientationExplorationSuccessState) return false;
        if (current.propositionCourante?.id != idProposition) return false;
        store.dispatch(OrientationExplorationDecisionAction(idProposition, decision));
        return true;
      },
    );
  }

  static OrientationMetierViewModel? _metierAt(OrientationExplorationSuccessState? state, int? index) {
    if (state == null || index == null) return null;
    final proposition = state.exploration.propositions.elementAtOrNull(index);
    return proposition == null ? null : OrientationMetierViewModel.from(proposition, numero: index + 1);
  }

  static FinExploration? _finExploration(OrientationExplorationSuccessState? state) {
    if (state == null || state.exploration.propositions.isEmpty || !state.isTerminee) return null;
    final metiersRetenus = state.metiersRetenus;
    if (metiersRetenus != null) {
      return FinExplorationRetenus([
        for (final (index, metier) in metiersRetenus.indexed)
          OrientationMetierViewModel.from(metier, numero: index + 1),
      ]);
    }
    return state.resultatEnEchec ? FinExplorationEnEchec() : FinExplorationEnAttente();
  }

  bool get isTerminee => displayState == DisplayState.CONTENT && courant == null;

  String get compteur => Strings.orientationCompteur(indexCourant + 1, total);

  String announceDecision(OrientationMetierViewModel metier, DecisionProposition decision) {
    final decided = decision == DecisionProposition.aime
        ? Strings.orientationJaimeA11y(metier.libelle)
        : Strings.orientationJePasseA11y(metier.libelle);
    final next = suivant;
    if (next == null) return decided;
    return Strings.orientationCarteSuivanteA11y(decided, Strings.orientationCompteur(next.numero, total), next.libelle);
  }

  @override
  List<Object?> get props => [displayState, courant, suivant, total, indexCourant, finExploration];
}

sealed class FinExploration extends Equatable {
  @override
  List<Object?> get props => [];
}

class FinExplorationEnAttente extends FinExploration {}

class FinExplorationEnEchec extends FinExploration {}

class FinExplorationRetenus extends FinExploration {
  final List<OrientationMetierViewModel> metiers;

  FinExplorationRetenus(this.metiers);

  @override
  List<Object?> get props => [metiers];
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
  final String? codeCentreInteretPrincipal;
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
    required this.codeCentreInteretPrincipal,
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
    final avecActivites = lignes.length > 1;
    final accesEmploi = proposition.accesEmploi?.trim();
    return OrientationMetierViewModel(
      idProposition: proposition.id,
      numero: numero,
      codeRome: proposition.codeRome,
      libelle: proposition.libelle,
      raisons: proposition.raisons.map((raison) => raison.libelle).toList(),
      codeCentreInteretPrincipal: proposition.raisons.firstOrNull?.codeCentreInteret,
      accroche: lignes.firstOrNull,
      activites: avecActivites ? lignes.sublist(1) : const [],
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
    codeCentreInteretPrincipal,
    accroche,
    activites,
    contextes,
    lieux,
    accesEmploi,
    lienMetierScope,
  ];
}
