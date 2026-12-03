import 'package:pass_emploi_app/poc_orientation/rome_models.dart';

// Le résumé pour décider, tiré de la fiche ROME : une phrase sur ce qu'on fait et les conditions qui comptent.

// La première ligne du « au quotidien » parle mieux qu'une définition générale.
String? phraseDuMetier(RomeFicheMetier fiche) => fiche.auQuotidien.firstOrNull ?? fiche.enBref;

// Libellés ROME des conditions de travail, raccourcis, des plus exigeantes aux plus douces.
const _conditions = [
  ('Travail de nuit', 'Travail de nuit'),
  ('Travail les week-ends et jours fériés', 'Week-ends et jours fériés'),
  ('Travail en horaires décalés', 'Horaires décalés'),
  ('Port et manipulation de charges lourdes ou encombrantes', 'Charges lourdes'),
  ('Station debout prolongée', 'Debout longtemps'),
  ('En zone frigorifique', 'Au froid'),
  ('Travail en extérieur', 'Dehors'),
  ('Déplacements professionnels', 'Déplacements'),
  ('Station assise prolongée', 'Assis longtemps'),
  ('Possibilité de télétravail', 'Télétravail possible'),
  ('Travail en journée', 'En journée'),
];

List<String> _libellesDesConditions(RomeFicheMetier fiche) => [
  for (final groupe in fiche.contextes) ...groupe.libelles,
];

List<String> conditionsMarquantes(RomeFicheMetier fiche, {int maximum = 3}) {
  final libelles = _libellesDesConditions(fiche).toSet();
  return [
    for (final (libelle, court) in _conditions)
      if (libelles.contains(libelle)) court,
  ].take(maximum).toList();
}
