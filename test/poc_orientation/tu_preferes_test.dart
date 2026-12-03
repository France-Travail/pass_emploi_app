import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';

const _gouts = [
  Riasec.social,
  Riasec.entreprenant,
  Riasec.conventionnel,
  Riasec.realiste,
  Riasec.artiste,
  Riasec.investigateur,
];

// Un jeune qui choisit toujours la famille qu'il préfère dans [gouts].
TestTuPreferes _repondreSelon(List<Riasec> gouts, {required int choix}) {
  var leTest = TestTuPreferes.nouveau();
  while (leTest.reponses.length < choix) {
    final duel = leTest.duelEnCours!;
    final enHaut = gouts.indexOf(duel.premiere.famille) < gouts.indexOf(duel.seconde.famille);
    leTest = leTest.repondre(enHaut ? ReponseDuel.premiere : ReponseDuel.seconde, hasard: Random(1));
  }
  return leTest;
}

TestTuPreferes _repondre(List<ReponseDuel> reponses) {
  return reponses.fold(TestTuPreferes.nouveau(), (leTest, reponse) => leTest.repondre(reponse, hasard: Random(1)));
}

Set<Riasec> _familles(DuelTest duel) => {duel.premiere.famille, duel.seconde.famille};

String _paire(DuelTest duel) => ([duel.premiere.famille.lettre, duel.seconde.famille.lettre]..sort()).join();

void main() {
  group('Les 15 premiers choix', () {
    test('chaque famille rencontre une fois chacune des 5 autres', () {
      expect(premierTour.length, 15);
      for (final a in Riasec.values) {
        for (final b in Riasec.values.where((b) => b.index > a.index)) {
          expect(premierTour.where((duel) => duel.oppose(a, b)).length, 1, reason: '${a.lettre}-${b.lettre}');
        }
        expect(premierTour.where((duel) => _familles(duel).contains(a)).length, 5, reason: a.nom);
      }
    });

    test('30 activités différentes, les 5 premières de chaque famille', () {
      final activites = [
        for (final duel in premierTour) ...[duel.premiere, duel.seconde],
      ];

      expect(activites.toSet().length, 30);
      expect(activites.every((activite) => activite.numero < 5), isTrue);
    });

    test('une famille n’est jamais dans deux choix de suite, et chacune est 2 ou 3 fois en haut', () {
      for (var i = 1; i < premierTour.length; i++) {
        expect(
          _familles(premierTour[i]).intersection(_familles(premierTour[i - 1])),
          isEmpty,
          reason: 'choix ${i + 1}',
        );
      }
      for (final famille in Riasec.values) {
        final enHaut = premierTour.where((duel) => duel.premiere.famille == famille).length;
        expect(enHaut, inInclusiveRange(2, 3), reason: famille.nom);
      }
    });

    test('chaque activité a un texte et un emoji, et 10 activités par famille', () {
      for (final famille in Riasec.values) {
        expect(activitesParFamille[famille]!.length, 10, reason: famille.nom);
        for (var numero = 0; numero < 10; numero++) {
          final activite = ActiviteTest(famille, numero);
          expect(activite.texte, isNotEmpty);
          expect(activite.emoji, isNotEmpty);
          expect(ActiviteTest.depuisCode(activite.code), activite);
        }
      }
    });
  });

  group('Les choix 16 à 24', () {
    test('après le 15e, 6 choix entre ses 4 familles préférées, avec des activités nouvelles', () {
      final leTest = _repondreSelon(_gouts, choix: 15);

      expect(leTest.duels.length, 21);
      expect(leTest.entreSesPreferees, isTrue);
      final temps2 = leTest.duels.skip(15).toList();
      expect(temps2.first, const DuelTest(ActiviteTest(Riasec.social, 5), ActiviteTest(Riasec.entreprenant, 5)));
      final preferees = {Riasec.social, Riasec.entreprenant, Riasec.conventionnel, Riasec.realiste};
      expect(temps2.every((duel) => preferees.containsAll(_familles(duel))), isTrue);
      expect(temps2.map(_paire).toSet().length, 6);
      final activites = [
        for (final duel in temps2) ...[duel.premiere, duel.seconde],
      ];
      expect(activites.every((activite) => activite.numero >= 5), isTrue);
      expect(activites.toSet().length, 12);
    });

    test('après le 21e, 3 choix entre ses 3 familles préférées, pour les départager', () {
      final leTest = _repondreSelon(_gouts, choix: 21);

      expect(leTest.duels.length, 24);
      final temps3 = leTest.duels.skip(21).map(_familles).toList();
      expect(temps3, [
        {Riasec.social, Riasec.entreprenant},
        {Riasec.social, Riasec.conventionnel},
        {Riasec.entreprenant, Riasec.conventionnel},
      ]);
      final toutes = [
        for (final duel in leTest.duels) ...[duel.premiere, duel.seconde],
      ];
      expect(toutes.toSet().length, 48);
    });

    test('les notes comptent les choix gagnés : ce jeune obtient les notes de Paul, la démo', () {
      final leTest = _repondreSelon(_gouts, choix: 24);

      expect(leTest.termine, isTrue);
      expect(leTest.duelEnCours, isNull);
      expect(leTest.notes, notesDePaul);
      expect(leTest.classement(), _gouts);
      expect(leTest.repondre(ReponseDuel.premiere), leTest);
    });
  });

  group('Égalités', () {
    test('à égalité, la famille qui a gagné leur duel passe devant ; « Aucun des deux » ne compte pas', () {
      final reponses = List.filled(15, ReponseDuel.aucune);
      reponses[0] = ReponseDuel.seconde; // Investigateur plutôt que Réaliste.
      reponses[4] = ReponseDuel.seconde; // Réaliste plutôt qu'Artistique.
      final leTest = _repondre(reponses.sublist(0, 14));

      expect(leTest.notes[Riasec.investigateur], 1);
      expect(leTest.notes[Riasec.realiste], 1);
      for (var graine = 0; graine < 10; graine++) {
        expect(leTest.classement(hasard: Random(graine)).take(2), [Riasec.investigateur, Riasec.realiste]);
      }
    });
  });

  group('« Choix précédent »', () {
    test('en revenant avant le 16e choix, les choix entre ses familles préférées disparaissent', () {
      final quinze = _repondreSelon(_gouts, choix: 15);

      final retour = quinze.revenir();

      expect(retour.reponses.length, 14);
      expect(retour.duels, premierTour);
      expect(retour.repondre(ReponseDuel.premiere).duels.length, 21);
    });

    test('en revenant avant le 22e choix, les 3 derniers disparaissent ; au début, rien ne change', () {
      final vingtEtUn = _repondreSelon(_gouts, choix: 21);

      expect(vingtEtUn.revenir().duels.length, 21);
      expect(vingtEtUn.revenir().reponses.length, 20);
      expect(_repondreSelon(_gouts, choix: 24).revenir().duels.length, 24);
      expect(TestTuPreferes.nouveau().revenir(), TestTuPreferes.nouveau());
    });
  });

  group('Reprise du test', () {
    test('le test en cours se relit tel quel', () {
      for (final choix in [0, 7, 16, 22, 24]) {
        final leTest = _repondreSelon(_gouts, choix: choix);
        expect(TestTuPreferes.fromJson(leTest.toJson()), leTest, reason: '$choix choix');
      }
    });

    test('un test illisible repart de zéro', () {
      final json = _repondreSelon(_gouts, choix: 15).toJson();

      expect(TestTuPreferes.fromJson(null), isNull);
      expect(TestTuPreferes.fromJson({'duels': json['duels'], 'reponses': 'pxp'}), isNull);
      expect(
        TestTuPreferes.fromJson({'duels': (json['duels'] as List).take(15).toList(), 'reponses': json['reponses']}),
        isNull,
      );
      expect(
        TestTuPreferes.fromJson({
          'duels': ['R12-I3', ...(json['duels'] as List).skip(1)],
          'reponses': 'p',
        }),
        isNull,
      );
      expect(TestTuPreferes.fromJson({'duels': (json['duels'] as List).take(10).toList(), 'reponses': ''}), isNull);
    });
  });

  test('le temps restant : 3 minutes au début, 2 au 12e choix, 1 au dernier', () {
    expect(TestTuPreferes.nouveau().minutesRestantes, 3);
    final onze = _repondreSelon(_gouts, choix: 11);
    expect(onze.numeroDuChoix, 12);
    expect(onze.minutesRestantes, 2);
    expect(_repondreSelon(_gouts, choix: 23).minutesRestantes, 1);
    expect(_repondreSelon(_gouts, choix: 24).numeroDuChoix, 24);
  });
}
