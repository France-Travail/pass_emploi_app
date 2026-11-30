import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/evenement_emploi/details/evenement_emploi_details_actions.dart';
import 'package:pass_emploi_app/features/evenement_emploi/details/evenement_emploi_details_state.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_details.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_modalite.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_places.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/evenement_emploi/evenement_emploi_item_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';
import 'package:redux/redux.dart';

class EvenementEmploiDetailsPageViewModel extends Equatable {
  final DisplayState displayState;
  final String? tag;
  final String titre;
  final String date;
  final String heure;
  final String lieu;
  final String? description;
  final String? url;
  final bool withPartageConseiller;
  final Function(String eventId) retry;
  final String? modaliteLabel;
  final List<String> etiquettes;
  final List<String> inscription;
  final List<String> sessions;
  final String? deroulement;
  final List<String> publics;
  final List<String> pourquoi;
  final List<EvenementEmploiIntervenant> entreprises;
  final List<EvenementEmploiOffreLiee> offres;
  final List<String> organisation;
  final String? itineraireAdresse;

  EvenementEmploiDetailsPageViewModel({
    required this.displayState,
    required this.tag,
    required this.titre,
    required this.date,
    required this.heure,
    required this.lieu,
    required this.description,
    required this.url,
    required this.withPartageConseiller,
    required this.retry,
    this.modaliteLabel,
    this.etiquettes = const [],
    this.inscription = const [],
    this.sessions = const [],
    this.deroulement,
    this.publics = const [],
    this.pourquoi = const [],
    this.entreprises = const [],
    this.offres = const [],
    this.organisation = const [],
    this.itineraireAdresse,
  });

  factory EvenementEmploiDetailsPageViewModel.create(Store<AppState> store) {
    final state = store.state.evenementEmploiDetailsState;
    final displayState = _displayState(state);
    final details = _details(state);

    if (details == null) return EvenementEmploiDetailsPageViewModel.blank(store, displayState);

    final enLigneSeulement = details.modalites.estEnLigneSeulement;
    final lieu = details.ville != null && details.codePostal != null ? "${details.codePostal} - ${details.ville}" : '';
    return EvenementEmploiDetailsPageViewModel(
      displayState: displayState,
      tag: details.typeEvenement,
      titre: details.titre ?? '',
      date: details.dateTimeDebut.toDayWithFullMonth(),
      heure: details.sessions.length > 1
          ? PocEvenementsStrings.plusieursHoraires
          : _heure(details.dateTimeDebut, details.dateTimeFin),
      lieu: enLigneSeulement ? '' : lieu,
      description: details.description,
      url: details.url,
      withPartageConseiller: store.state.hasChat(),
      retry: (eventId) => store.dispatch(EvenementEmploiDetailsRequestAction(eventId)),
      modaliteLabel: switch (details.modalites) {
        final modalites when modalites.estEnLigneSeulement => PocEvenementsStrings.enLigne,
        final modalites when modalites.estHybride => PocEvenementsStrings.enPresentielEtEnLigne,
        _ => null,
      },
      etiquettes: etiquettesEvenement(publics: details.publics, operations: details.operations),
      inscription: _inscription(details),
      sessions: details.sessions.length > 1 ? details.sessions.map(_session).toList() : const [],
      deroulement: details.deroulement,
      publics: details.publics,
      pourquoi: [...details.objectifs, ...details.benefices.where((b) => !details.objectifs.contains(b))],
      entreprises: details.intervenants,
      offres: details.offres,
      organisation: [
        if (details.organisateur != null) details.organisateur!,
        if (details.etablissement != null) details.etablissement!,
        if (enLigneSeulement && (details.ville != null || details.codePostal != null))
          PocEvenementsStrings.organiseA(lieuAvecDepartement(details.ville, details.codePostal)),
      ],
      itineraireAdresse: enLigneSeulement || lieu.isEmpty ? null : _adresse(details),
    );
  }

  factory EvenementEmploiDetailsPageViewModel.blank(Store<AppState> store, DisplayState displayState) {
    return EvenementEmploiDetailsPageViewModel(
      displayState: displayState,
      tag: '',
      titre: '',
      date: '',
      heure: '',
      lieu: '',
      description: '',
      url: null,
      withPartageConseiller: false,
      retry: (eventId) => store.dispatch(EvenementEmploiDetailsRequestAction(eventId)),
    );
  }

  @override
  List<Object?> get props => [
    displayState,
    tag,
    titre,
    date,
    heure,
    lieu,
    description,
    url,
    withPartageConseiller,
    modaliteLabel,
    etiquettes,
    inscription,
    sessions,
    deroulement,
    publics,
    pourquoi,
    entreprises,
    offres,
    organisation,
    itineraireAdresse,
  ];
}

DisplayState _displayState(EvenementEmploiDetailsState state) {
  return switch (state) {
    EvenementEmploiDetailsSuccessState _ => DisplayState.CONTENT,
    EvenementEmploiDetailsFailureState _ => DisplayState.FAILURE,
    _ => DisplayState.LOADING,
  };
}

EvenementEmploiDetails? _details(EvenementEmploiDetailsState state) {
  return switch (state) { final EvenementEmploiDetailsSuccessState e => e.details, _ => null };
}

String _heure(DateTime? heureDebut, DateTime? heureFin) {
  if (heureDebut == null || heureFin == null) return '';
  return "${heureDebut.toHourWithHSeparator()} - ${heureFin.toHourWithHSeparator()}";
}

List<String> _inscription(EvenementEmploiDetails details) {
  final EvenementEmploiPlaces? places = details.places;
  return [
    if (places != null && places.complet) PocEvenementsStrings.completListeAttente,
    if (places != null && !places.complet && places.totalPresentiel > 0)
      PocEvenementsStrings.placesPresentiel(places.restantesPresentiel),
    if (places != null && !places.complet && places.totalDistance > 0)
      PocEvenementsStrings.placesEnLigne(places.restantesDistance),
    if (details.url != null) PocEvenementsStrings.inscriptionCompteFranceTravail,
  ];
}

String _session(EvenementEmploiSession session) {
  final jour = session.debut.toDayOfWeekWithFullMonth();
  final heures = "${session.debut.toHourWithHSeparator()} - ${session.fin.toHourWithHSeparator()}";
  return "$jour · $heures${PocEvenementsStrings.sessionPlaces(session.placesRestantes)}";
}

// Sans adresse dans la réponse, Maps / Plans cherche le lieu à ses coordonnées, sinon à sa ville.
String _adresse(EvenementEmploiDetails details) {
  if (details.latitude != null && details.longitude != null) return "${details.latitude},${details.longitude}";
  return "${details.codePostal ?? ''} ${details.ville ?? ''}".trim();
}
