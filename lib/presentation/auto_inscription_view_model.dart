import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_state.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_state.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

class AutoInscriptionViewModel extends Equatable {
  final DisplayState displayState;
  final String? errorMessage;
  final String eventTitle;
  final bool estConflitHoraire;

  factory AutoInscriptionViewModel.create(Store<AppState> store, String sessionId) {
    final state = store.state.autoInscriptionState;
    final error = state is AutoInscriptionFailureState ? state.error : null;
    return AutoInscriptionViewModel(
      displayState: _displayState(store),
      errorMessage: _errorMessage(store),
      eventTitle: _eventTitle(store),
      estConflitHoraire: error is AutoInscriptionConflitHoraire && error.sessionId == sessionId,
    );
  }

  AutoInscriptionViewModel({
    required this.displayState,
    required this.errorMessage,
    required this.eventTitle,
    this.estConflitHoraire = false,
  });

  @override
  List<Object?> get props => [
    displayState,
    errorMessage,
    eventTitle,
    estConflitHoraire,
  ];
}

String _eventTitle(Store<AppState> store) {
  final state = store.state.sessionMiloDetailsState;
  if (state is SessionMiloDetailsSuccessState) {
    return Strings.autoInscriptionConfirmation(state.details.nomSession);
  }
  return "";
}

DisplayState _displayState(Store<AppState> store) {
  return switch (store.state.autoInscriptionState) {
    AutoInscriptionFailureState(error: AutoInscriptionConflitHoraire()) => DisplayState.LOADING,
    AutoInscriptionFailureState() => DisplayState.FAILURE,
    AutoInscriptionSuccessState() => DisplayState.CONTENT,
    _ => DisplayState.LOADING,
  };
}

String? _errorMessage(Store<AppState> store) {
  final state = store.state.autoInscriptionState;
  if (state is AutoInscriptionFailureState) {
    return switch (state.error) {
      AutoInscriptionNombrePlacesInsuffisantes() => Strings.nombreDePlacesInssufisantesError,
      AutoInscriptionConseillerInactif() => Strings.conseillerInactifError,
      AutoInscriptionConflitHoraire() || AutoInscriptionGenericError() => null,
    };
  }
  return null;
}
