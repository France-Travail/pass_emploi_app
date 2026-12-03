import 'package:flutter/widgets.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:intl/intl.dart';
import 'package:pass_emploi_app/poc_orientation/pistes_pour_toi.dart';

// Petits éléments communs aux écrans des métiers : nombres à la française, pictogramme de la raison d'un métier.

// L'espace fine insécable du format français est presque invisible avec la police Marianne (« 1146 ») : les milliers
// sont séparés par une espace insécable ordinaire, comme sur les maquettes (« 1 923 »).
String nombreFrancais(int nombre) => NumberFormat.decimalPattern('fr_FR').format(nombre).replaceAll('\u202f', '\u00a0');

IconData iconeDeLaSource(SourcePiste source) => switch (source) {
  SourcePiste.conseiller => DsfrIcons.userUserLine,
  SourcePiste.franceTravail => DsfrIcons.businessBriefcaseLine,
  SourcePiste.parcoursFranceTravail => DsfrIcons.documentFileTextLine,
  SourcePiste.questionnaire => DsfrIcons.documentSurveyLine,
  SourcePiste.test => DsfrIcons.mapCompass3Line,
  SourcePiste.centresInteret => DsfrIcons.userUserHeartLine,
  SourcePiste.favori => DsfrIcons.healthHeartLine,
  SourcePiste.recherche => DsfrIcons.systemSearchLine,
  SourcePiste.diagoriente => DsfrIcons.othersLightbulbLine,
  SourcePiste.metierProche => DsfrIcons.mapRoadMapLine,
};
