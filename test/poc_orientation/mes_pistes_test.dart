import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';

import '../doubles/spies.dart';

const _boulanger = RomeMetierResume(code: 'D1102', libelle: 'Boulanger / Boulangère', riasecMajeur: 'R');
const _estheticien = RomeMetierResume(code: 'D1208', libelle: 'Esthéticien / Esthéticienne');
const _vendeur = RomeMetierResume(code: 'D1214', libelle: 'Vendeur / Vendeuse en habillement');

void main() {
  late FlutterSecureStorageSpy stockage;
  final pistes = MesPistes.instance;

  setUp(() {
    stockage = FlutterSecureStorageSpy(delay: Duration.zero);
    pistes.reinitialiser();
    pistes.utiliser(stockage);
  });

  group('Avis sur un métier', () {
    test('« Ça me tente » garde le métier, dont la fiche est déjà lue', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);

      pistes.meTente(_boulanger);

      final piste = pistes.value.piste('D1102')!;
      expect(piste.avis, AvisMetier.meTente);
      expect(piste.faites, {ActionPiste.lireFiche});
      expect(piste.prochaineAction, ActionPiste.voirVideo);
      expect(pistes.value.quiTentent, [piste]);
    });

    test('les étapes se cochent quand le jeune les ouvre, et la suivante prend le relais', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.meTente(_boulanger);

      pistes.marquer('D1102', ActionPiste.voirVideo, faite: true);
      expect(pistes.value.piste('D1102')!.prochaineAction, ActionPiste.echangerAvecUnPro);

      pistes.marquer('D1102', ActionPiste.echangerAvecUnPro, faite: true);
      pistes.marquer('D1102', ActionPiste.faireUneImmersion, faite: true);
      pistes.marquer('D1102', ActionPiste.regarderLesFormations, faite: true);
      expect(pistes.value.piste('D1102')!.prochaineAction, isNull);

      pistes.marquer('D1102', ActionPiste.voirVideo, faite: false);
      expect(pistes.value.piste('D1102')!.prochaineAction, ActionPiste.voirVideo);
    });

    test('« Pas pour moi » retire le métier de la liste, sans demander pourquoi ni perdre les étapes faites', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.meTente(_boulanger);
      pistes.marquer('D1102', ActionPiste.voirVideo, faite: true);

      pistes.pasPourMoi(_boulanger);

      final piste = pistes.value.piste('D1102')!;
      expect(piste.avis, AvisMetier.pasPourMoi);
      expect(piste.raisons, isEmpty);
      expect(piste.faites, {ActionPiste.lireFiche, ActionPiste.voirVideo});
      expect(pistes.value.quiTentent, isEmpty);
      expect(pistes.value.misDeCote, [piste]);
    });

    test('« Annuler » remet le métier tel qu’il était, à sa place', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.meTente(_boulanger);
      pistes.meTente(_estheticien);
      pistes.marquer('D1102', ActionPiste.voirVideo, faite: true);
      final avant = pistes.value.piste('D1102')!;

      pistes.pasPourMoi(_boulanger);
      pistes.remettre(avant);

      expect(pistes.value.pistes, [avant, pistes.value.piste('D1208')]);
    });

    test('changer d’avis efface les raisons, et une piste garde sa place dans la liste', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.pasPourMoi(_boulanger, raisons: {RaisonPasPourMoi.salaire});
      pistes.meTente(_estheticien);

      pistes.meTente(_boulanger);

      expect(pistes.value.pistes.map((piste) => piste.code), ['D1102', 'D1208']);
      expect(pistes.value.piste('D1102')!.raisons, isEmpty);
      expect(pistes.value.quiTentent.length, 2);
    });

    test('le cœur touché une seconde fois retire le métier ; « Annuler » le remet à sa place', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.meTente(_boulanger);
      pistes.meTente(_estheticien);
      pistes.meTente(_vendeur);
      final avant = pistes.value.piste('D1208')!;

      final retrait = RetraitAnnulable(_estheticien, avant);
      pistes.oublier('D1208');
      expect(pistes.value.pistes.map((piste) => piste.code), ['D1102', 'D1214']);

      retrait.annuler();
      expect(pistes.value.pistes, [pistes.value.piste('D1102'), avant, pistes.value.piste('D1214')]);
    });

    test('« Annuler » après « Pas pour moi » sur un métier qui n’était pas gardé l’oublie', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      final retrait = RetraitAnnulable(_boulanger, null);
      pistes.pasPourMoi(_boulanger);

      retrait.annuler();

      expect(pistes.value.pistes, isEmpty);
    });
  });

  group('À découvrir', () {
    test('un nouveau test remplace les métiers que le précédent avait proposés, pas ceux de « Ce que j’aime »', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.ajouterADecouvrir(SourceAjout.centresInteret, [_estheticien], 'Prendre soin des autres');
      pistes.ajouterADecouvrir(SourceAjout.test, [_boulanger], 'Réaliste et Social');

      pistes.ajouterADecouvrir(SourceAjout.test, [_vendeur], 'Entreprenant');

      expect(pistes.value.ajouts, const [
        AjoutAuTri(metier: _estheticien, source: SourceAjout.centresInteret, detail: 'Prendre soin des autres'),
        AjoutAuTri(metier: _vendeur, source: SourceAjout.test, detail: 'Entreprenant'),
      ]);
    });

    test('« Voir 6 autres métiers » ajoute les nouveaux aux précédents, sans doublon', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.ajouterADecouvrir(SourceAjout.test, [_boulanger, _estheticien], 'Réaliste');

      pistes.ajouterADecouvrir(SourceAjout.test, [_estheticien, _vendeur], 'Réaliste', remplacer: false);

      expect(pistes.value.ajouts.map((ajout) => ajout.metier.code), ['D1102', 'D1208', 'D1214']);
    });
  });

  group('Mémoire sur le téléphone', () {
    test('les métiers, le profil, les thèmes et le test en cours sont gardés au nom du jeune', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.meTente(_boulanger);
      pistes.pasPourMoi(_estheticien);
      pistes.enregistrerProfilRiasec({Riasec.social: 9, Riasec.realiste: 7});
      pistes.enregistrerCentresInteret(['La cuisine']);
      pistes.ajouterADecouvrir(SourceAjout.test, [_vendeur], 'Social et Réaliste');
      pistes.enregistrerTest(TestTuPreferes.nouveau().repondre(ReponseDuel.premiere).repondre(ReponseDuel.aucune));
      final avant = pistes.value;
      await Future<void>.delayed(Duration.zero);

      pistes.reinitialiser();
      pistes.utiliser(stockage);
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);

      expect(pistes.value, avant);
      expect(pistes.value.profilRiasec!.dominants, [Riasec.social, Riasec.realiste]);
      expect(pistes.value.testEnCours!.numeroDuChoix, 3);
    });

    test('un autre compte sur le même téléphone ne voit pas les métiers du premier', () async {
      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      pistes.meTente(_boulanger);
      await Future<void>.delayed(Duration.zero);

      await pistes.ouvrirSession(jeune: 'jeune-2', demo: false);
      expect(pistes.value.pistes, isEmpty);

      await pistes.ouvrirSession(jeune: 'jeune-1', demo: false);
      expect(pistes.value.pistes.single.code, 'D1102');
    });

    test('en démo, rien n’est écrit sur le téléphone et tout repart de zéro à chaque entrée', () async {
      pistes.demarrerDemo();
      await pistes.ouvrirSession(jeune: 'DEMO', demo: true);
      pistes.meTente(_boulanger);
      await Future<void>.delayed(Duration.zero);

      expect(await stockage.read(key: 'poc_orientation_mes_pistes_DEMO'), isNull);
      expect(pistes.value.pistes, isNotEmpty);

      pistes.demarrerDemo();
      expect(pistes.value.pistes, isEmpty);
    });

    test('une donnée abîmée ou d’une ancienne version ne bloque pas le POC', () {
      expect(MesPistesEtat.lire('pas du json'), const MesPistesEtat());
      final etat = MesPistesEtat.lire(
        jsonEncode({
          'pistes': [
            {
              'metier': {'code': 'D1102', 'libelle': 'Boulanger / Boulangère'},
              'avis': 'meTente',
              'faites': ['lireFiche', 'actionDisparue'],
            },
            {'avis': 'meTente'},
          ],
          'riasec': {'S': 6, 'X': 3},
          'testEnCours': {'duels': ['abc'], 'reponses': 'p'},
        }),
      );

      expect(etat.pistes.single.faites, {ActionPiste.lireFiche});
      expect(etat.scoresRiasec, {Riasec.social: 6});
      expect(etat.testEnCours, isNull);
    });
  });

  test('le profil gardé redonne le classement du test, égalités comprises', () {
    var leTest = TestTuPreferes.nouveau();
    while (!leTest.termine) {
      final reponse = leTest.reponses.length.isEven ? ReponseDuel.premiere : ReponseDuel.aucune;
      leTest = leTest.repondre(reponse, hasard: Random(3));
    }

    final classement = leTest.classement(hasard: Random(7));
    final profil = RiasecProfil.depuisScores(leTest.notesClassees(hasard: Random(7)));

    expect(profil.ordre, classement);
  });
}
