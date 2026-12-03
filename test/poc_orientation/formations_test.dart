import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_orientation/formations.dart';
import 'package:pass_emploi_app/poc_orientation/inserjeunes.dart';
import 'package:pass_emploi_app/poc_orientation/poc_orientation_strings.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/faits_metier.dart';

dynamic _demo(String fichier) => jsonDecode(File('assets/mode_demo/$fichier.json').readAsStringSync());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Se former, dans l’app', () {
    test('les diplômes Onisep du métier sont rangés dans l’app, sans appel réseau', () async {
      final diplomes = await FormationsClient.instance.diplomes('D1102');

      expect(diplomes.map((diplome) => diplome.libelle), containsAll(['CAP boulanger', 'BP boulanger']));
      final cap = diplomes.firstWhere((diplome) => diplome.libelle == 'CAP boulanger');
      expect(
        PocOrientationStrings.formationsDiplome(cap),
        "certificat d'aptitude professionnelle · 2 ans · niveau CAP ou équivalent",
      );
      expect(cap.lien, startsWith('https://www.onisep.fr/'));
      expect(await FormationsClient.instance.diplomes('X0000'), isEmpty);
    });

    test('en démo, l’alternance autour de Lille vient du catalogue de l’apprentissage, la plus proche d’abord', () async {
      final formations = await FormationsClient.instance.alternance('D1102', departement: null, modeDemo: true);

      expect(formations, isNotEmpty);
      final distances = [for (final formation in formations) formation.distanceKm!];
      expect(distances, orderedEquals([...distances]..sort()));
      expect(distances.last, lessThanOrEqualTo(30));
      expect(
        PocOrientationStrings.formationsAlternanceDetail(formations.first),
        matches(RegExp(r'^Lille · \d+,\d km · \d ans?$')),
      );
    });

    test('un vrai compte sans lieu n’appelle rien', () async {
      expect(await FormationsClient.instance.alternance('D1102', departement: null, modeDemo: false), isEmpty);
      expect(await FormationsClient.instance.continues('D1102', departement: null, modeDemo: false), isEmpty);
    });

    test('les formations pour adultes de Mon Compte Formation disent la durée, le coût et les sessions', () {
      final formation = FormationContinue.depuisMonCompteFormation({
        'intitule_formation': 'CAP Boulanger',
        'nom_of': 'Chambre de métiers',
        'nombre_heures_total_mean': 560.4,
        'frais_ttc_tot_mean': 6720.0,
        'nb_session_active': 2,
        'nb_session_a_distance': 1,
      });

      expect(
        PocOrientationStrings.formationsContinueDetail(formation, nombreFrancais),
        '560 h · environ ${nombreFrancais(6720)} € · 2 sessions · à distance possible',
      );
      final demo = _demo('poc_orientation_formations_continues')['metiers']['D1102'] as List;
      expect(demo, isNotEmpty);
    });

    test('les intitulés en majuscules du catalogue deviennent lisibles, le diplôme garde ses majuscules', () {
      expect(intituleLisible('BOULANGER (CAP)'), 'Boulanger (CAP)');
      expect(intituleLisible('BOULANGER-PÂTISSIER (BAC PRO)'), 'Boulanger-pâtissier (BAC PRO)');
      expect(intituleLisible('Boulanger (CAP)'), 'Boulanger (CAP)');
    });

    test('sans fiche ROME, InserJeunes cherche au moins le nom du métier', () {
      expect(motsClesDuLibelle('Boulanger / Boulangère'), ['boulanger']);
      expect(motsClesDuLibelle('Chef / Cheffe de rayon produits alimentaires'), ['rayon']);
    });
  });
}
