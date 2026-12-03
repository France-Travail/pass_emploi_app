import 'dart:math';

import 'package:pass_emploi_app/poc_orientation/rome_models.dart';

// Les 6 familles de goûts. Le jeune lit leur nom en mots simples (« Aider les autres ») ; le nom officiel RIASEC
// (« Social ») reste pour le conseiller, dans le message partagé.
enum Riasec {
  realiste(
    'R',
    'Réaliste',
    nomJeune: 'Travailler de tes mains',
    aimer: 'travailler de tes mains',
    ouLon: 'où l’on travaille de ses mains',
    dansCeMetier: ('on', 'travaille de ses mains'),
  ),
  investigateur(
    'I',
    'Investigateur',
    nomJeune: 'Comprendre, chercher',
    aimer: 'comprendre et chercher',
    ouLon: 'où l’on cherche à comprendre',
    dansCeMetier: ('on', 'cherche à comprendre'),
  ),
  artiste(
    'A',
    'Artistique',
    nomJeune: 'Créer',
    aimer: 'créer',
    ouLon: 'où l’on crée',
    dansCeMetier: ('on', 'crée'),
  ),
  social(
    'S',
    'Social',
    nomJeune: 'Aider les autres',
    aimer: 'aider les autres',
    ouLon: 'où l’on aide les autres',
    dansCeMetier: ('on', 'aide les autres'),
  ),
  entreprenant(
    'E',
    'Entreprenant',
    nomJeune: 'Convaincre, mener',
    aimer: 'convaincre',
    ouLon: 'où il faut convaincre',
    dansCeMetier: ('il faut', 'convaincre'),
  ),
  conventionnel(
    'C',
    'Conventionnel',
    nomJeune: 'Organiser',
    aimer: 'organiser',
    ouLon: 'où l’on organise',
    dansCeMetier: ('on', 'organise'),
  );

  const Riasec(
    this.lettre,
    this.nom, {
    required this.nomJeune,
    required this.aimer,
    required this.ouLon,
    required this.dansCeMetier,
  });

  final String lettre;

  // Le nom officiel, pour le conseiller.
  final String nom;

  // « Aider les autres » : le nom que lit le jeune.
  final String nomJeune;

  // « Tu aimes aider les autres »
  final String aimer;

  // « des métiers où l'on aide les autres »
  final String ouLon;

  // « Dans ce métier, on aide les autres » : le début, puis ce qui est mis en gras.
  final (String, String) dansCeMetier;

  static Riasec? deLettre(String? lettre) => values.where((type) => type.lettre == lettre).firstOrNull;
}

// Mode démo : les notes de Paul, le jeune de la démo, après ses 24 choix (Social 10, Entreprenant 7…), pour montrer
// le résultat sans faire le test.
const notesDePaul = {
  Riasec.social: 10,
  Riasec.entreprenant: 7,
  Riasec.conventionnel: 4,
  Riasec.realiste: 2,
  Riasec.artiste: 1,
  Riasec.investigateur: 0,
};

class RiasecProfil {
  RiasecProfil._(this.scores, this.ordre);

  // Un métier est retenu s'il atteint 85 % de la meilleure adéquation trouvée pour ce profil.
  static const _seuilAdequation = 0.85;

  final Map<Riasec, int> scores;
  final List<Riasec> ordre;

  // À égalité, les familles gardent l'ordre où elles sont rangées dans [scoresGardes] : celui du test, qui départage
  // par les duels gagnés.
  factory RiasecProfil.depuisScores(Map<Riasec, int> scoresGardes) {
    final scores = {for (final type in Riasec.values) type: scoresGardes[type] ?? 0};
    final rang = {for (final (index, type) in scoresGardes.keys.indexed) type: index};
    int rangDe(Riasec type) => rang[type] ?? Riasec.values.length + type.index;
    final ordre = [...Riasec.values]
      ..sort((a, b) {
        final ecart = scores[b]!.compareTo(scores[a]!);
        return ecart != 0 ? ecart : rangDe(a).compareTo(rangDe(b));
      });
    return RiasecProfil._(scores, ordre);
  }

  // Aucune famille ne se détache : les choix partent dans tous les sens (ou « Aucun des deux » partout).
  bool get estPlat => scores[ordre.first]! - scores[ordre.last]! <= 2;

  // Les 2 familles dominantes, plus une 3e si elle est à égalité avec la 2e.
  List<Riasec> get dominants {
    final deuxieme = scores[ordre[1]]!;
    return [ordre[0], ordre[1], if (scores[ordre[2]] == deuxieme) ordre[2]];
  }

  // Proximité (cosinus) entre le profil du jeune et celui du métier, où la lettre principale compte double :
  // un métier qui partage les deux dominantes du jeune passe devant un métier qui n'en partage qu'une.
  double adequation(RomeMetierResume metier) {
    final majeur = Riasec.deLettre(metier.riasecMajeur);
    if (majeur == null) return 0;
    final mineur = Riasec.deLettre(metier.riasecMineur);
    final poids = {majeur: 2, if (mineur != null && mineur != majeur) mineur: 1};
    final produit = poids.entries.fold<int>(0, (somme, entree) => somme + entree.value * scores[entree.key]!);
    final normeProfil = sqrt(scores.values.fold<int>(0, (somme, score) => somme + score * score));
    final normeMetier = sqrt(poids.values.fold<int>(0, (somme, valeur) => somme + valeur * valeur));
    return normeProfil == 0 ? 0 : produit / (normeProfil * normeMetier);
  }

  // Les métiers les plus proches du profil (au moins 85 % de la meilleure adéquation).
  List<RomeMetierResume> metiersCorrespondants(List<RomeMetierResume> metiers) {
    return _classer(metiers, seuil: _seuilAdequation);
  }

  // Tous les métiers qui partagent au moins une famille avec le profil, des plus proches aux plus lointains.
  List<RomeMetierResume> metiersClasses(List<RomeMetierResume> metiers) => _classer(metiers, seuil: 0);

  // Les meilleurs métiers d'abord ; à adéquation égale, les domaines alternent pour éviter 20 métiers voisins.
  List<RomeMetierResume> _classer(List<RomeMetierResume> metiers, {required double seuil}) {
    final adequations = {for (final metier in metiers) metier.code: adequation(metier)};
    final meilleure = adequations.values.fold<double>(0, max);
    if (meilleure == 0) return [];
    final notes = {for (final entree in adequations.entries) entree.key: entree.value / meilleure};
    final retenus = metiers.where((metier) => notes[metier.code]! > 0 && notes[metier.code]! >= seuil).toList()
      ..sort((a, b) {
        final ecart = notes[b.code]!.compareTo(notes[a.code]!);
        return ecart != 0 ? ecart : a.libelle.compareTo(b.libelle);
      });
    return _alternerLesDomaines(retenus, notes);
  }

  static List<RomeMetierResume> _alternerLesDomaines(List<RomeMetierResume> tries, Map<String, double> notes) {
    final resultat = <RomeMetierResume>[];
    var debut = 0;
    while (debut < tries.length) {
      final palier = (notes[tries[debut].code]! * 20).round();
      var fin = debut;
      while (fin < tries.length && (notes[tries[fin].code]! * 20).round() == palier) {
        fin++;
      }
      final parDomaine = <String?, List<RomeMetierResume>>{};
      for (final metier in tries.sublist(debut, fin)) {
        parDomaine.putIfAbsent(metier.grandDomaine, () => []).add(metier);
      }
      final files = parDomaine.values.toList();
      for (var rang = 0; files.any((file) => rang < file.length); rang++) {
        for (final file in files) {
          if (rang < file.length) resultat.add(file[rang]);
        }
      }
      debut = fin;
    }
    return resultat;
  }
}

// Les familles du métier (lettre principale d'abord), pour « Pourquoi ce métier pour toi ? ».
List<Riasec> famillesDuMetier(String? riasecMajeur, String? riasecMineur) {
  return {Riasec.deLettre(riasecMajeur), Riasec.deLettre(riasecMineur)}.nonNulls.toList();
}
