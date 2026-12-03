import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/partage_conseiller.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';

const _boulanger = RomeMetierResume(code: 'D1102', libelle: 'Boulanger / Boulangère');
const _animateur = RomeMetierResume(code: 'K2111', libelle: 'Animateur / Animatrice petite enfance');
const _estheticien = RomeMetierResume(code: 'D1208', libelle: 'Esthéticien / Esthéticienne');

void main() {
  test('le message cite les métiers qui le tentent, son profil et ses thèmes, en vouvoyant le conseiller', () {
    const etat = MesPistesEtat(
      pistes: [
        Piste(metier: _boulanger, avis: AvisMetier.meTente),
        Piste(metier: _animateur, avis: AvisMetier.meTente),
        Piste(metier: _estheticien, avis: AvisMetier.pasPourMoi),
      ],
      scoresRiasec: {Riasec.social: 9, Riasec.realiste: 7, Riasec.artiste: 2},
      centresInteret: ['La cuisine', 'Prendre soin des autres'],
    );

    expect(
      messagePourLeConseiller(etat),
      'Bonjour,\n'
      'Voici les métiers qui me tentent :\n'
      '- Boulanger / Boulangère\n'
      '- Animateur / Animatrice petite enfance\n'
      'D’après mes réponses à un test, mon profil RIASEC est Social et Réaliste.\n'
      'J’aime : la cuisine, prendre soin des autres.\n'
      'Pourrons-nous en parler ensemble ?',
    );
  });

  test('des goûts variés ne donnent pas de profil, et sans thème il n’y a pas de ligne « J’aime »', () {
    const etat = MesPistesEtat(
      pistes: [Piste(metier: _boulanger, avis: AvisMetier.meTente)],
      scoresRiasec: {
        Riasec.social: 3,
        Riasec.realiste: 3,
        Riasec.artiste: 2,
        Riasec.conventionnel: 2,
        Riasec.investigateur: 1,
        Riasec.entreprenant: 1,
      },
    );

    expect(
      messagePourLeConseiller(etat),
      'Bonjour,\n'
      'Voici les métiers qui me tentent :\n'
      '- Boulanger / Boulangère\n'
      'Pourrons-nous en parler ensemble ?',
    );
  });

  test('« Aucun ne me tente » demande de l’aide au conseiller, avec le profil du test', () {
    const etat = MesPistesEtat(scoresRiasec: notesDePaul);

    expect(
      messageAucunNeMeTente(etat),
      'Bonjour,\n'
      'J’ai fait le test pour trouver des métiers qui me ressemblent, mais aucun ne me tente pour l’instant.\n'
      'D’après mes réponses à un test, mon profil RIASEC est Social et Entreprenant.\n'
      'Pourriez-vous m’aider à trouver des idées ?',
    );
  });

  test('en démo, le message partagé s’ajoute à la messagerie fictive, puis repart de zéro', () {
    PocMessagesDemo.vider();

    PocMessagesDemo.ajouter('Bonjour');

    expect(PocMessagesDemo.messages.single.content, 'Bonjour');
    PocMessagesDemo.vider();
    expect(PocMessagesDemo.messages, isEmpty);
  });
}
