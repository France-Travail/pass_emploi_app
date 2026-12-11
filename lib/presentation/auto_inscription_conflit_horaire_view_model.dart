import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';
import 'package:redux/redux.dart';

class AutoInscriptionConflitHoraireViewModel extends Equatable {
  final String titre;
  final String description;
  final VoidCallback onVoirAgenda;

  const AutoInscriptionConflitHoraireViewModel({
    required this.titre,
    required this.description,
    required this.onVoirAgenda,
  });

  static AutoInscriptionConflitHoraireViewModel? create(Store<AppState> store, String sessionId) {
    final state = store.state.autoInscriptionState;
    if (state is! AutoInscriptionFailureState) return null;
    final error = state.error;
    if (error is! AutoInscriptionConflitHoraire || error.sessionId != sessionId) return null;

    return AutoInscriptionConflitHoraireViewModel(
      titre: Strings.autoInscriptionConflitHoraireTitre,
      description: _description(error.evenement),
      onVoirAgenda: () => store.dispatch(HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation)),
    );
  }

  @override
  List<Object?> get props => [titre, description];
}

String _description(EvenementEnConflit? evenement) {
  if (evenement == null) return Strings.autoInscriptionConflitHoraireDescription;
  return Strings.autoInscriptionConflitHoraireDescriptionAvecEvenement(
    evenement.titre,
    evenement.debut.toDay(),
    evenement.debut.toHour(),
    evenement.fin.toHour(),
  );
}
