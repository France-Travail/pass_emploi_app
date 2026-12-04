import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';

void main() {
  group('le simulateur Aides Jeunes, reconnu à son adresse', () {
    test('toutes ses pages, quels que soient le chemin et la casse', () {
      for (final url in [
        'https://mes-aides.1jeune1solution.beta.gouv.fr/',
        'https://mes-aides.1jeune1solution.beta.gouv.fr',
        pocAidesJeunesAdresse,
        pocAidesJeunesAdresseNavigateur,
        'https://MES-AIDES.1jeune1solution.beta.gouv.fr/simulation/individu/demandeur/date_naissance',
        ' https://mes-aides.1jeune1solution.beta.gouv.fr/ ',
      ]) {
        expect(pocEstLeSimulateurAidesJeunes(url), isTrue, reason: url);
      }
    });

    test('ni les autres sites, ni les adresses qui lui ressemblent', () {
      for (final url in [
        null,
        '',
        'mes-aides.1jeune1solution.beta.gouv.fr',
        'https://mes-aides.francetravail.fr/mobilite/financer-vos-permis',
        'https://www.1jeune1solution.gouv.fr/mes-aides',
        'https://mes-aides.1jeune1solution.beta.gouv.fr.exemple.com/',
        'https://exemple.com/?suite=https://mes-aides.1jeune1solution.beta.gouv.fr/',
        'ftp://mes-aides.1jeune1solution.beta.gouv.fr/',
        'https://episol.net',
      ]) {
        expect(pocEstLeSimulateurAidesJeunes(url), isFalse, reason: url);
      }
    });

    test('la suggestion du plan qui y mène : un lien vers le simulateur, ni un conseil, ni un autre lien', () {
      ActionPlanAction suggestion(ActionPlanActionKind kind, String? url) {
        return ActionPlanAction(id: 'id', label: 'Libellé', kind: kind, url: url);
      }

      const simulateur = 'https://mes-aides.1jeune1solution.beta.gouv.fr/';
      expect(pocEstLaTacheAidesJeunes(suggestion(ActionPlanActionKind.link, simulateur)), isTrue);
      expect(pocEstLaTacheAidesJeunes(suggestion(ActionPlanActionKind.advice, simulateur)), isFalse);
      expect(pocEstLaTacheAidesJeunes(suggestion(ActionPlanActionKind.link, 'https://restoducoeur.org')), isFalse);
      expect(pocEstLaTacheAidesJeunes(suggestion(ActionPlanActionKind.link, null)), isFalse);
    });
  });

  group('une page demandée depuis le simulateur', () {
    test('une autre page du simulateur reste dans l’app', () {
      expect(
        pocAidesNavigation('https://mes-aides.1jeune1solution.beta.gouv.fr/simulation/resultats'),
        PocAidesNavigation.resteDansLeSimulateur,
      );
    });

    test('« Faire la demande », vers un autre domaine, part dans le navigateur', () {
      for (final url in [
        'https://www.caf.fr/allocataires/mes-services-en-ligne/faire-une-demande-de-prestation',
        'https://www.service-public.fr/particuliers/vosdroits/F12345',
        'http://www.exemple.fr/',
        'https://mes-aides.1jeune1solution.beta.gouv.fr.exemple.com/',
      ]) {
        expect(pocAidesNavigation(url), PocAidesNavigation.ouvreDansLeNavigateur, reason: url);
      }
    });

    test('un e-mail ou un numéro de téléphone s’ouvre hors de l’app', () {
      expect(pocAidesNavigation('mailto:contact@exemple.fr'), PocAidesNavigation.ouvreDansLeNavigateur);
      expect(pocAidesNavigation('tel:0102030405'), PocAidesNavigation.ouvreDansLeNavigateur);
    });

    test('un cadre intégré à la page (vidéo, carte) ne change pas de page : il reste', () {
      expect(
        pocAidesNavigation('https://www.exemple-video.fr/embed/1', cadrePrincipal: false),
        PocAidesNavigation.resteDansLeSimulateur,
      );
    });

    test('une page vide ou produite par le simulateur reste ; un script ou une adresse illisible est bloqué', () {
      expect(pocAidesNavigation('about:blank'), PocAidesNavigation.resteDansLeSimulateur);
      expect(
        pocAidesNavigation('blob:https://mes-aides.1jeune1solution.beta.gouv.fr/1234'),
        PocAidesNavigation.resteDansLeSimulateur,
      );
      expect(pocAidesNavigation('javascript:alert(1)'), PocAidesNavigation.bloquee);
      expect(pocAidesNavigation('pas une adresse'), PocAidesNavigation.bloquee);
    });
  });
}
