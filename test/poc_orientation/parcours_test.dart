import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_orientation/contexte_jeune.dart';
import 'package:pass_emploi_app/poc_orientation/marche_travail.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/mes_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/pistes_pour_toi.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';

dynamic _demo(String fichier) => jsonDecode(File('assets/mode_demo/$fichier.json').readAsStringSync());

final _metiersDeLaDemo = [for (final json in _demo('poc_orientation_metiers') as List) RomeMetierResume.fromJson(json)];
final _metiersAvecFiche = _metiersDeLaDemo.where((metier) => aUneFicheDeDemo(metier.code)).toList();
final _marcheDeLille = MarcheTravail.fromJson(_demo('poc_orientation_marche_travail'));

const _boulanger = RomeMetierResume(code: 'D1102', libelle: 'Boulanger / Boulangère');
const _boucher = RomeMetierResume(code: 'D1101', libelle: 'Boucher / Bouchère');
const _patissier = RomeMetierResume(code: 'D1104', libelle: 'Pâtissier / Pâtissière');

Piste _piste(
  RomeMetierResume metier, {
  AvisMetier avis = AvisMetier.meTente,
  Set<ActionPiste> faites = const {ActionPiste.lireFiche},
}) {
  return Piste(metier: metier, avis: avis, faites: faites);
}

List<String> _codes(Iterable<RomeMetierResume> metiers) => [for (final metier in metiers) metier.code];

void main() {
  group('Le résultat du test', () {
    test('Paul, le jeune de la démo, se détache : plutôt Social, puis Entreprenant', () {
      final profil = RiasecProfil.depuisScores(notesDePaul);

      expect(profil.estPlat, isFalse);
      expect(profil.dominants, [Riasec.social, Riasec.entreprenant]);
    });

    test('Paul se voit proposer 6 métiers dont la fiche est dans la démo, au-delà du commerce', () {
      final metiers = metiersDuTest(RiasecProfil.depuisScores(notesDePaul), _metiersAvecFiche, const MesPistesEtat());

      expect(_codes(metiers), ['G1204', 'D1501', 'G1203', 'D1408', 'G1703', 'D1403']);
      expect(metiers.map((metier) => metier.riasecMajeur).toSet(), {'S', 'E'});
    });

    test('les 6 plus proches, sans les métiers déjà triés ; « Voir 6 autres métiers » donne les suivants', () {
      final profil = RiasecProfil.depuisScores({Riasec.social: 10, Riasec.realiste: 8, Riasec.artiste: 2});
      final ordre = {
        for (final metier in [
          ...profil.metiersCorrespondants(_metiersDeLaDemo),
          ...profil.metiersClasses(_metiersDeLaDemo),
        ])
          metier.code: metier,
      }.values.toList();
      final etat = MesPistesEtat(pistes: [_piste(ordre[0], avis: AvisMetier.pasPourMoi), _piste(ordre[2])]);

      final premiers = metiersDuTest(profil, _metiersDeLaDemo, etat);
      final autres = metiersDuTest(profil, _metiersDeLaDemo, etat, dejaMontres: _codes(premiers).toSet());

      expect(premiers, [ordre[1], ...ordre.sublist(3, 8)]);
      expect(autres, ordre.sublist(8, 14));
    });

    test('des goûts variés : un métier par famille, de la plus choisie à la moins choisie', () {
      final profil = RiasecProfil.depuisScores({
        Riasec.artiste: 3,
        Riasec.realiste: 3,
        Riasec.social: 2,
        Riasec.investigateur: 2,
        Riasec.entreprenant: 1,
        Riasec.conventionnel: 1,
      });
      expect(profil.estPlat, isTrue);

      final varies = metiersVaries(profil, _metiersAvecFiche, const MesPistesEtat());

      expect([for (final varie in varies) varie.famille], [Riasec.artiste, Riasec.realiste, Riasec.social]);
      for (final varie in varies) {
        expect(varie.metier.riasecMajeur, varie.famille.lettre);
      }
      final dejaGarde = MesPistesEtat(pistes: [_piste(varies.first.metier)]);
      expect(metiersVaries(profil, _metiersAvecFiche, dejaGarde).first.metier, isNot(varies.first.metier));
    });
  });

  test('ce que le jeune aime : les métiers communs à plusieurs thèmes d’abord, puis dans l’ordre de ROME', () {
    final etat = MesPistesEtat(pistes: [_piste(_patissier)]);
    final beaucoup = [for (var i = 0; i < 12; i++) RomeMetierResume(code: 'X$i', libelle: 'Métier $i')];

    expect(
      metiersDesCentres([
        [_boulanger, _patissier, _boucher],
        [_boucher, _patissier],
      ], etat),
      [_boucher, _boulanger],
    );
    expect(metiersDesCentres([beaucoup], const MesPistesEtat()), beaucoup.take(6).toList());
    expect(metiersDesCentres([beaucoup], const MesPistesEtat(), dejaMontres: {'X0', 'X1'}), beaucoup.sublist(2, 8));
  });

  group('À découvrir', () {
    test('les métiers du test et de ce que le jeune aime arrivent avec leur raison', () {
      const etat = MesPistesEtat(
        ajouts: [
          AjoutAuTri(metier: _boucher, source: SourceAjout.centresInteret, detail: 'La cuisine'),
          AjoutAuTri(metier: _boulanger, source: SourceAjout.test, detail: 'Réaliste et Social'),
          AjoutAuTri(metier: _boulanger, source: SourceAjout.centresInteret, detail: 'La cuisine'),
        ],
      );

      final aDecouvrir = proposerDesPistes(const ContexteJeune(), etat);

      expect(_codes([for (final piste in aDecouvrir) piste.metier]), ['D1102', 'D1101']);
      expect([for (final raison in aDecouvrir.first.raisons) raison.texte], [
        ParcoursMetiersTextes.dApresTesChoix,
        ParcoursMetiersTextes.dApresCeQueTuAimes,
      ]);
    });

    test('un métier trié ne revient pas, même proposé de nouveau par le test', () {
      final etat = MesPistesEtat(
        pistes: [_piste(_boulanger, avis: AvisMetier.pasPourMoi)],
        ajouts: const [AjoutAuTri(metier: _boulanger, source: SourceAjout.test, detail: 'Réaliste')],
      );

      expect(proposerDesPistes(const ContexteJeune(), etat), isEmpty);
    });
  });

  test('la prochaine étape d’un métier gardé suit les 5 étapes, puis mène aux offres', () {
    expect(prochaineEtapeDeLaPiste(_piste(_boulanger)), ParcoursMetiersTextes.commenceParLaVideo);
    expect(
      prochaineEtapeDeLaPiste(_piste(_boulanger, faites: {ActionPiste.lireFiche, ActionPiste.voirVideo})),
      ParcoursMetiersTextes.ensuitePro,
    );
    expect(
      prochaineEtapeDeLaPiste(_piste(_boulanger, faites: ActionPiste.values.toSet()..remove(ActionPiste.faireUneImmersion))),
      ParcoursMetiersTextes.ensuiteImmersion,
    );
    expect(prochaineEtapeDeLaPiste(_piste(_boulanger, faites: ActionPiste.values.toSet())), ParcoursMetiersTextes.ensuiteOffres);
  });

  group('La démo', () {
    test('chaque famille a au moins 3 métiers avec une fiche, et chaque fiche ses chiffres de Lille', () {
      for (final type in Riasec.values) {
        final metiers = _metiersAvecFiche.where((metier) => metier.riasecMajeur == type.lettre);
        expect(metiers.length, greaterThanOrEqualTo(3), reason: type.nom);
      }
      expect(_metiersAvecFiche.length, codesDesFichesDeDemo.length);
      for (final metier in _metiersAvecFiche) {
        expect(_marcheDeLille.chiffres(metier.code), isNotNull, reason: metier.code);
        final fiche = File('assets/mode_demo/${pocOrientationFicheDeDemo(metier.code)}.json');
        expect(fiche.existsSync(), isTrue, reason: metier.code);
      }
    });

    test('seuls les métiers dont la fiche est dans la démo peuvent être proposés', () {
      expect(aUneFicheDeDemo('D1102'), isTrue);
      expect(aUneFicheDeDemo('G1204'), isTrue);
      expect(aUneFicheDeDemo('J1506'), isFalse);
    });
  });
}
