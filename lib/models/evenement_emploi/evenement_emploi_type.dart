import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/ui/strings.dart';

enum EvenementEmploiType {
  reunionInformation(Strings.evenementEmploiTypeReunionInformation),
  forum(Strings.evenementEmploiTypeForum),
  conference(Strings.evenementEmploiTypeConference),
  atelier(Strings.evenementEmploiTypeAtelier),
  salonEnLigne(Strings.evenementEmploiTypeSalonEnLigne),
  jobDating(Strings.evenementEmploiTypeJobDating),
  visiteEntreprise(Strings.evenementEmploiTypeVisiteEntreprise),
  portesOuvertes(Strings.evenementEmploiTypePortesOuvertes);

  const EvenementEmploiType(this.label);

  final String label;
}

EvenementEmploiType? evenementEmploiTypeFromLabel(String label) {
  final cle = _cleDuLibelle(label);
  for (final type in EvenementEmploiType.values) {
    if (_cleDuLibelle(type.label) == cle) return type;
  }
  return null;
}

// France Travail écrit « Job dating » et « Visites d'entreprise », nos libellés « Job Dating » et « Visite d'entreprise ».
String _cleDuLibelle(String libelle) {
  return libelle.trim().toLowerCase().replaceAll('’', "'").replaceAll('visites', 'visite');
}

const evenementEmploiDefaultEmoji = '📅';

Color get evenementEmploiDefaultEmojiBackground => DsfrColors.blueCumulus950;

// Types renvoyés par France Travail mais absents de son référentiel publié (donc du filtre « Type »).
const _emojiPermanence = '🙋';
const _clePermanence = 'permanence';

String evenementEmploiEmoji(String libelleType) {
  final type = evenementEmploiTypeFromLabel(libelleType);
  if (type != null) return type.emoji;
  if (_cleDuLibelle(libelleType) == _clePermanence) return _emojiPermanence;
  return evenementEmploiDefaultEmoji;
}

Color evenementEmploiEmojiBackground(String libelleType) {
  final type = evenementEmploiTypeFromLabel(libelleType);
  if (type != null) return type.emojiBackground;
  if (_cleDuLibelle(libelleType) == _clePermanence) return DsfrColors.yellowTournesol950;
  return evenementEmploiDefaultEmojiBackground;
}

extension EvenementEmploiTypeVisual on EvenementEmploiType {
  String get emoji => switch (this) {
    EvenementEmploiType.reunionInformation => 'ℹ️',
    EvenementEmploiType.forum => '🤝',
    EvenementEmploiType.conference => '🎤',
    EvenementEmploiType.atelier => '🛠️',
    EvenementEmploiType.salonEnLigne => '💻',
    EvenementEmploiType.jobDating => '💼',
    EvenementEmploiType.visiteEntreprise => '🏢',
    EvenementEmploiType.portesOuvertes => '🚪',
  };

  Color get emojiBackground => switch (this) {
    EvenementEmploiType.reunionInformation => DsfrColors.blueCumulus950,
    EvenementEmploiType.forum => DsfrColors.greenMenthe950,
    EvenementEmploiType.conference => DsfrColors.purpleGlycine925,
    EvenementEmploiType.atelier => DsfrColors.brownCaramel950,
    EvenementEmploiType.salonEnLigne => DsfrColors.blueFrance950,
    EvenementEmploiType.jobDating => DsfrColors.pinkTuile925,
    EvenementEmploiType.visiteEntreprise => DsfrColors.greenTilleulVerveine950,
    EvenementEmploiType.portesOuvertes => DsfrColors.success950,
  };
}
