import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_modalite.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_places.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_type.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';

class EvenementEmploiItemViewModel extends Equatable {
  final String id;
  final String type;
  final String titre;
  final String dateLabel;
  final String heureLabel;
  final String locationLabel;
  final String emoji;
  final Color emojiBackground;
  final String? modaliteLabel;
  final bool enLigneSeulement;
  final List<String> etiquettes;
  final String? placesLabel;

  EvenementEmploiItemViewModel({
    required this.id,
    required this.type,
    required this.titre,
    required this.dateLabel,
    required this.heureLabel,
    required this.locationLabel,
    required this.emoji,
    required this.emojiBackground,
    this.modaliteLabel,
    this.enLigneSeulement = false,
    this.etiquettes = const [],
    this.placesLabel,
  });

  factory EvenementEmploiItemViewModel.create(EvenementEmploi evenement) {
    final enLigneSeulement = evenement.modalites.estEnLigneSeulement;
    return EvenementEmploiItemViewModel(
      id: evenement.id,
      type: evenement.type,
      titre: evenement.titre,
      dateLabel: evenement.dateDebut.toDay(),
      heureLabel: '${evenement.dateDebut.toHourWithHSeparator()} - ${evenement.dateFin.toHourWithHSeparator()}',
      locationLabel: enLigneSeulement
          ? PocEvenementsStrings.enLigneOrganiseA(lieuAvecDepartement(evenement.ville, evenement.codePostal))
          : '${evenement.codePostal} ${evenement.ville}',
      emoji: evenementEmploiEmoji(evenement.type),
      emojiBackground: evenementEmploiEmojiBackground(evenement.type),
      modaliteLabel: _modaliteLabel(evenement.modalites),
      enLigneSeulement: enLigneSeulement,
      etiquettes: etiquettesEvenement(publics: evenement.publics, operations: evenement.operations),
      placesLabel: _placesLabel(evenement.places),
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    titre,
    dateLabel,
    heureLabel,
    locationLabel,
    emoji,
    emojiBackground,
    modaliteLabel,
    enLigneSeulement,
    etiquettes,
    placesLabel,
  ];
}

String? _modaliteLabel(List<EvenementEmploiModalite> modalites) {
  if (modalites.estEnLigneSeulement) return PocEvenementsStrings.enLigne;
  if (modalites.estHybride) return PocEvenementsStrings.enPresentielEtEnLigne;
  return null;
}

const _seuilPlacesAffichees = 5;

String? _placesLabel(EvenementEmploiPlaces? places) {
  if (places == null || places.sansLimite) return null;
  if (places.complet) return PocEvenementsStrings.complet;
  if (places.restantes <= _seuilPlacesAffichees) return PocEvenementsStrings.plusQue(places.restantes);
  return null;
}

/// « Nancy (54) » : la ville de l'organisateur et son département.
String lieuAvecDepartement(String? ville, String? codePostal) {
  final departement = _departement(codePostal);
  final nom = ville?.trim() ?? '';
  if (departement == null) return nom;
  return nom.isEmpty ? departement : '$nom ($departement)';
}

String? _departement(String? codePostal) {
  final code = codePostal?.trim() ?? '';
  if (code.length < 2) return null;
  if (code.startsWith('97') && code.length >= 3) return code.substring(0, 3);
  return code.substring(0, 2);
}

List<String> etiquettesEvenement({required List<String> publics, required List<String> operations}) {
  return [
    if (publics.any((public) => public.toLowerCase().contains('jeune'))) PocEvenementsStrings.etiquetteJeunes,
    if (operations.any((operation) => operation.toLowerCase().contains('1 jeune 1 solution')))
      PocEvenementsStrings.etiquette1jeune1solution,
  ];
}
