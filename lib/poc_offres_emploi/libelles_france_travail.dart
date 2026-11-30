import 'package:flutter/material.dart';
import 'package:pass_emploi_app/poc_offres_emploi/poc_offres_emploi_strings.dart';

// Libellés du référentiel « typesContrats » de l'API Offres d'emploi de France Travail (lu en recette le 28/11/2026).
// CDI et CDD gardent leur forme courte, comme dans les offres de France Travail (« CDI », « CDD - 6 Mois »).
// MIS reste « Intérim », comme dans les offres (« Intérim - 3 Mois ») et comme avant dans l'app.
const _libellesTypesContrats = {
  'CCE': 'Profession commerciale',
  'DDI': 'Contrat durée déterminée insertion',
  'DDT': 'CDD Tremplin',
  'DIN': 'CDI Intérimaire',
  'FRA': 'Franchise',
  'LIB': 'Profession libérale',
  'MIS': 'Intérim',
  'REP': 'Reprise d’entreprise',
  'SAI': 'Contrat travail saisonnier',
  'TTI': 'Contrat travail temporaire insertion',
};

/// Libellé du type de contrat : celui de l'offre s'il est connu, sinon celui du référentiel de France Travail.
String libelleTypeContrat({required String code, String? libelleDeLOffre}) {
  if (libelleDeLOffre != null && libelleDeLOffre.trim().isNotEmpty) return libelleDeLOffre.trim();
  return _libellesTypesContrats[code] ?? code;
}

/// « Publiée aujourd'hui », « Publiée hier », « Publiée il y a 3 jours », en jours du calendrier.
String libellePublication(DateTime datePublication, {DateTime? maintenant}) {
  final aujourdhui = DateUtils.dateOnly(maintenant ?? DateTime.now());
  final jourPublication = DateUtils.dateOnly(datePublication.toLocal());
  final jours = aujourdhui.difference(jourPublication).inDays;
  if (jours <= 0) return PocOffresEmploiStrings.publieeAujourdhui;
  if (jours == 1) return PocOffresEmploiStrings.publieeHier;
  return PocOffresEmploiStrings.publieeIlYA(jours);
}
