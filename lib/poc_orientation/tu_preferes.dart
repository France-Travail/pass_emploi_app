import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';

// « Tu préfères… » : 24 choix entre deux activités, pour trouver les familles de goûts du jeune (RIASEC).
// - Choix 1 à 15 : chaque famille rencontre une fois chacune des 5 autres, chaque activité ne sert qu'une fois.
// - Choix 16 à 21 : 6 choix entre ses 4 familles préférées, avec des activités nouvelles.
// - Choix 22 à 24 : 3 choix entre ses 3 familles préférées, pour les départager.
// La note d'une famille est le nombre de fois où le jeune l'a choisie ; « Aucun des deux » ne compte pour rien.

// 10 activités par famille : les 5 premières servent aux choix 1 à 15, les 5 suivantes aux choix 16 à 24.
const activitesParFamille = <Riasec, List<(String, String)>>{
  Riasec.realiste: [
    ('Réparer un vélo ou un scooter', '🔧'),
    ('Travailler dehors, au grand air', '🌳'),
    ('Construire ou monter un meuble', '🔨'),
    ('Conduire un engin ou une machine', '🚜'),
    ('Travailler de tes mains avec des outils', '🛠️'),
    ('Soigner et nourrir des animaux', '🐴'),
    ('Cultiver un potager ou entretenir un jardin', '🌱'),
    ('Cuisiner un repas pour plusieurs personnes', '🍳'),
    ('Faire des travaux dans une maison (peinture, électricité, plomberie)', '🧰'),
    ('Fabriquer des pièces ou des objets avec des machines', '⚙️'),
  ],
  Riasec.investigateur: [
    ('Comprendre comment marche le corps humain', '🧬'),
    ('Faire des expériences scientifiques', '🧪'),
    ('Chercher la cause d’une panne', '🔍'),
    ('Résoudre des énigmes ou des casse-têtes', '🧩'),
    ('Faire des recherches pour bien comprendre un sujet', '📚'),
    ('Observer la nature, les animaux ou les étoiles pour les comprendre', '🔭'),
    ('Comprendre comment fonctionne un ordinateur ou une application', '💻'),
    ('Tester plusieurs solutions pour trouver la meilleure', '💡'),
    ('Lire ou regarder des documentaires pour apprendre', '📺'),
    ('Examiner des échantillons au microscope', '🔬'),
  ],
  Riasec.artiste: [
    ('Dessiner ou peindre', '🎨'),
    ('Faire de la musique ou chanter', '🎵'),
    ('Prendre des photos ou monter des vidéos', '📷'),
    ('Écrire des histoires, des textes ou des chansons', '✍️'),
    ('Décorer un lieu ou créer des vêtements', '🧵'),
    ('Jouer la comédie ou danser sur scène', '🎭'),
    ('Créer des images, des logos ou des affiches sur ordinateur', '🖥️'),
    ('Coiffer, maquiller ou créer un style', '💇'),
    ('Créer des objets ou des bijoux à la main', '💍'),
    ('Créer des contenus pour les réseaux sociaux', '📱'),
  ],
  Riasec.social: [
    ('Aider quelqu’un qui traverse une période difficile', '🤝'),
    ('Expliquer une leçon à quelqu’un', '📖'),
    ('T’occuper d’enfants', '🧸'),
    ('Prendre soin de personnes âgées ou malades', '🩺'),
    ('Accueillir et renseigner des gens', '🙋'),
    ('Animer des jeux ou des activités pour un groupe', '🎲'),
    ('Écouter quelqu’un et lui donner des conseils', '👂'),
    ('Entraîner une équipe ou donner un cours de sport', '⚽'),
    ('Aider des personnes à faire leurs démarches', '📝'),
    ('Soigner des blessures ou donner les premiers secours', '🩹'),
  ],
  Riasec.entreprenant: [
    ('Convaincre les autres de te suivre dans un projet', '📣'),
    ('Vendre un produit à un client', '🛍️'),
    ('Diriger une équipe', '🧭'),
    ('Lancer ton propre projet ou ton entreprise', '🚀'),
    ('Négocier un prix ou un accord', '💰'),
    ('Prendre la parole devant un groupe', '🎤'),
    ('Monter un événement et y faire venir du monde', '🎉'),
    ('Défendre une idée ou une cause', '✊'),
    ('Trouver de nouveaux clients', '📈'),
    ('Décider pour un groupe quand il faut trancher', '⚖️'),
  ],
  Riasec.conventionnel: [
    ('Classer des documents pour tout retrouver', '🗂️'),
    ('Tenir un budget ou des comptes', '🧮'),
    ('Remplir des tableaux avec soin', '📊'),
    ('Suivre une procédure précise, étape par étape', '📋'),
    ('Vérifier qu’il n’y a pas d’erreur dans un travail', '✅'),
    ('Préparer un planning pour que tout soit prêt à l’heure', '📅'),
    ('Tenir une caisse et rendre la monnaie', '💶'),
    ('Gérer un stock : compter, ranger, commander', '📦'),
    ('Préparer une commande sans rien oublier', '🛒'),
    ('Organiser un voyage ou une sortie dans les moindres détails', '🗺️'),
  ],
};

class ActiviteTest extends Equatable {
  const ActiviteTest(this.famille, this.numero);

  final Riasec famille;
  final int numero;

  String get texte => activitesParFamille[famille]![numero].$1;

  String get emoji => activitesParFamille[famille]![numero].$2;

  String get code => '${famille.lettre}$numero';

  static ActiviteTest? depuisCode(String code) {
    if (code.length < 2) return null;
    final famille = Riasec.deLettre(code[0]);
    final numero = int.tryParse(code.substring(1));
    if (famille == null || numero == null || numero < 0 || numero >= activitesParFamille[famille]!.length) return null;
    return ActiviteTest(famille, numero);
  }

  @override
  List<Object?> get props => [famille, numero];
}

// Un choix : l'activité du haut, celle du bas.
class DuelTest extends Equatable {
  const DuelTest(this.premiere, this.seconde);

  final ActiviteTest premiere;
  final ActiviteTest seconde;

  String get code => '${premiere.code}-${seconde.code}';

  bool oppose(Riasec a, Riasec b) {
    return (premiere.famille == a && seconde.famille == b) || (premiere.famille == b && seconde.famille == a);
  }

  static DuelTest? depuisCode(String code) {
    final morceaux = code.split('-');
    if (morceaux.length != 2) return null;
    final premiere = ActiviteTest.depuisCode(morceaux[0]);
    final seconde = ActiviteTest.depuisCode(morceaux[1]);
    return premiere == null || seconde == null ? null : DuelTest(premiere, seconde);
  }

  @override
  List<Object?> get props => [premiere, seconde];
}

enum ReponseDuel {
  premiere('p'),
  seconde('s'),
  aucune('a');

  const ReponseDuel(this.code);

  final String code;

  static ReponseDuel? depuisCode(String code) => values.where((reponse) => reponse.code == code).firstOrNull;
}

DuelTest _duel(Riasec haut, int numeroHaut, Riasec bas, int numeroBas) {
  return DuelTest(ActiviteTest(haut, numeroHaut), ActiviteTest(bas, numeroBas));
}

const _r = Riasec.realiste;
const _i = Riasec.investigateur;
const _a = Riasec.artiste;
const _s = Riasec.social;
const _e = Riasec.entreprenant;
const _c = Riasec.conventionnel;

// Les 15 premiers choix : un tour complet. Chaque famille est 2 ou 3 fois en haut, jamais dans deux choix de suite.
final premierTour = List<DuelTest>.unmodifiable([
  _duel(_r, 0, _i, 3),
  _duel(_a, 1, _s, 2),
  _duel(_e, 4, _c, 1),
  _duel(_i, 0, _s, 3),
  _duel(_a, 4, _r, 2),
  _duel(_s, 1, _e, 1),
  _duel(_i, 4, _c, 3),
  _duel(_a, 2, _e, 3),
  _duel(_s, 0, _r, 1),
  _duel(_i, 1, _a, 0),
  _duel(_c, 4, _r, 4),
  _duel(_e, 0, _i, 2),
  _duel(_s, 4, _c, 0),
  _duel(_r, 3, _e, 2),
  _duel(_c, 2, _a, 3),
]);

class TestTuPreferes extends Equatable {
  const TestTuPreferes._(this.duels, this.reponses);

  factory TestTuPreferes.nouveau() => TestTuPreferes._(premierTour, const []);

  static const nombreDeChoix = 24;
  static const finDuPremierTemps = 15;
  static const finDuDeuxiemeTemps = 21;

  // Un choix prend environ 7 secondes et demie : 24 choix, environ 3 minutes.
  static const _secondesParChoix = 7.5;

  // Les choix prévus jusqu'ici : 15, puis 21 après le 15e, puis 24 après le 21e.
  final List<DuelTest> duels;
  final List<ReponseDuel> reponses;

  bool get commence => reponses.isNotEmpty;

  bool get termine => reponses.length >= nombreDeChoix;

  // Le numéro du choix affiché, de 1 à 24.
  int get numeroDuChoix => min(reponses.length + 1, nombreDeChoix);

  DuelTest? get duelEnCours => termine ? null : duels[reponses.length];

  // Choix 16 à 24 : entre ses familles préférées.
  bool get entreSesPreferees => reponses.length >= finDuPremierTemps;

  // « Encore 2 minutes » au 12e choix.
  int get minutesRestantes => ((nombreDeChoix - reponses.length) * _secondesParChoix / 60).ceil();

  Map<Riasec, int> get notes {
    final notes = {for (final famille in Riasec.values) famille: 0};
    for (final famille in _gagnants()) {
      notes[famille] = notes[famille]! + 1;
    }
    return notes;
  }

  // Les familles par note ; à égalité, celle qui a gagné leurs duels passe devant, puis le hasard.
  List<Riasec> classement({Random? hasard, Iterable<Riasec> familles = Riasec.values}) {
    final notes = this.notes;
    final restantes = [...familles];
    final parNote = <int, List<Riasec>>{};
    for (final famille in restantes) {
      parNote.putIfAbsent(notes[famille]!, () => []).add(famille);
    }
    final ordreDesNotes = parNote.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final note in ordreDesNotes) ..._departager(parNote[note]!, hasard ?? Random())];
  }

  List<Riasec> _departager(List<Riasec> aEgalite, Random hasard) {
    if (aEgalite.length < 2) return aEgalite;
    final victoires = {for (final famille in aEgalite) famille: 0};
    for (var i = 0; i < reponses.length; i++) {
      final duel = duels[i];
      final gagnante = _gagnante(duel, reponses[i]);
      final perdante = gagnante == duel.premiere.famille ? duel.seconde.famille : duel.premiere.famille;
      if (gagnante != null && victoires.containsKey(gagnante) && victoires.containsKey(perdante)) {
        victoires[gagnante] = victoires[gagnante]! + 1;
      }
    }
    final parVictoires = <int, List<Riasec>>{};
    for (final famille in aEgalite) {
      parVictoires.putIfAbsent(victoires[famille]!, () => []).add(famille);
    }
    final ordre = parVictoires.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final nombre in ordre) ...(parVictoires[nombre]!..shuffle(hasard))];
  }

  // Les notes rangées dans l'ordre du classement : à égalité, le profil garde cet ordre (voir RiasecProfil).
  Map<Riasec, int> notesClassees({Random? hasard}) {
    final notes = this.notes;
    return {for (final famille in classement(hasard: hasard)) famille: notes[famille]!};
  }

  TestTuPreferes repondre(ReponseDuel reponse, {Random? hasard}) {
    if (termine) return this;
    final suivant = TestTuPreferes._(duels, [...reponses, reponse]);
    final nombre = suivant.reponses.length;
    if (nombre == finDuPremierTemps) {
      final preferees = suivant.classement(hasard: hasard).take(4).toList();
      return TestTuPreferes._([...duels.take(finDuPremierTemps), ...suivant._deuxiemeTemps(preferees)], suivant.reponses);
    }
    if (nombre == finDuDeuxiemeTemps) {
      final duTemps2 = {for (final duel in duels.skip(finDuPremierTemps)) ...[duel.premiere.famille, duel.seconde.famille]};
      final preferees = suivant.classement(hasard: hasard, familles: duTemps2).take(3).toList();
      return TestTuPreferes._([...duels.take(finDuDeuxiemeTemps), ...suivant._troisiemeTemps(preferees)], suivant.reponses);
    }
    return suivant;
  }

  // « Choix précédent » : en revenant avant le 16e (ou le 22e) choix, les choix qui en dépendaient disparaissent.
  TestTuPreferes revenir() {
    if (reponses.isEmpty) return this;
    final restantes = reponses.sublist(0, reponses.length - 1);
    final aGarder = switch (restantes.length) {
      < finDuPremierTemps => finDuPremierTemps,
      < finDuDeuxiemeTemps => finDuDeuxiemeTemps,
      _ => nombreDeChoix,
    };
    return TestTuPreferes._(duels.take(aGarder).toList(), restantes);
  }

  // Les 6 paires de ses 4 familles préférées, deux par deux sans famille commune : (1-2, 3-4), (1-3, 2-4), (1-4, 2-3).
  List<DuelTest> _deuxiemeTemps(List<Riasec> f) {
    final paires = [(f[0], f[1]), (f[2], f[3]), (f[0], f[2]), (f[1], f[3]), (f[0], f[3]), (f[1], f[2])];
    return _avecActivitesNouvelles(paires);
  }

  List<DuelTest> _troisiemeTemps(List<Riasec> f) => _avecActivitesNouvelles([(f[0], f[1]), (f[0], f[2]), (f[1], f[2])]);

  // Chaque famille reprend ses activités à partir de la 6e (numéro 5), dans l'ordre ; le haut et le bas alternent.
  List<DuelTest> _avecActivitesNouvelles(List<(Riasec, Riasec)> paires) {
    final prochaine = {for (final famille in Riasec.values) famille: 5};
    for (final duel in duels.skip(finDuPremierTemps).take(reponses.length - finDuPremierTemps)) {
      for (final activite in [duel.premiere, duel.seconde]) {
        prochaine[activite.famille] = max(prochaine[activite.famille]!, activite.numero + 1);
      }
    }
    final resultat = <DuelTest>[];
    for (final (index, (haut, bas)) in paires.indexed) {
      final premiere = ActiviteTest(haut, prochaine[haut]!);
      final seconde = ActiviteTest(bas, prochaine[bas]!);
      prochaine[haut] = prochaine[haut]! + 1;
      prochaine[bas] = prochaine[bas]! + 1;
      resultat.add(index.isEven ? DuelTest(premiere, seconde) : DuelTest(seconde, premiere));
    }
    return resultat;
  }

  Iterable<Riasec> _gagnants() sync* {
    for (var i = 0; i < reponses.length; i++) {
      if (_gagnante(duels[i], reponses[i]) case final famille?) yield famille;
    }
  }

  static Riasec? _gagnante(DuelTest duel, ReponseDuel reponse) => switch (reponse) {
    ReponseDuel.premiere => duel.premiere.famille,
    ReponseDuel.seconde => duel.seconde.famille,
    ReponseDuel.aucune => null,
  };

  Map<String, dynamic> toJson() => {
    'duels': [for (final duel in duels) duel.code],
    'reponses': reponses.map((reponse) => reponse.code).join(),
  };

  // Lecture tolérante : un test illisible (version précédente du POC) repart de zéro.
  static TestTuPreferes? fromJson(dynamic json) {
    if (json is! Map || json['duels'] is! List || json['reponses'] is! String) return null;
    final duels = [for (final code in json['duels'] as List) code is String ? DuelTest.depuisCode(code) : null];
    final reponses = [for (final code in (json['reponses'] as String).split('')) ReponseDuel.depuisCode(code)];
    if (duels.contains(null) || reponses.contains(null)) return null;
    if (![finDuPremierTemps, finDuDeuxiemeTemps, nombreDeChoix].contains(duels.length)) return null;
    final complet = duels.length == nombreDeChoix && reponses.length == nombreDeChoix;
    if (!complet && reponses.length >= duels.length) return null;
    return TestTuPreferes._([...duels.nonNulls], [...reponses.nonNulls]);
  }

  @override
  List<Object?> get props => [duels, reponses];
}
