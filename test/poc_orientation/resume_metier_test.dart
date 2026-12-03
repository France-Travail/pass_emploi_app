import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_orientation/resume_metier.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';

RomeFicheMetier _fiche(String fichier) {
  return RomeFicheMetier.fromJson(jsonDecode(File('assets/mode_demo/$fichier.json').readAsStringSync()));
}

void main() {
  final boulanger = _fiche('poc_orientation_fiche_metier');
  final chefDeRayon = _fiche('poc_orientation_fiche_D1502');

  test('le résumé dit ce qu’on fait au quotidien plutôt que la définition générale', () {
    expect(
      phraseDuMetier(boulanger),
      'Prépare et réalise des produits de boulangerie et de viennoiserie selon les règles d\'hygiène et de sécurité '
      'alimentaires',
    );
  });

  test('les conditions qui comptent passent en premier, 3 au plus (4 sur la fiche), avec des mots courts', () {
    expect(conditionsMarquantes(boulanger), ['Travail de nuit', 'Week-ends et jours fériés', 'Charges lourdes']);
    expect(conditionsMarquantes(chefDeRayon), ['Week-ends et jours fériés', 'Charges lourdes', 'Debout longtemps']);
    expect(conditionsMarquantes(boulanger, maximum: 4), [
      'Travail de nuit',
      'Week-ends et jours fériés',
      'Charges lourdes',
      'Debout longtemps',
    ]);
  });

  test('chaque fiche de la démo donne une phrase pour la carte du métier', () {
    final fichiers = Directory('assets/mode_demo')
        .listSync()
        .map((fichier) => fichier.uri.pathSegments.last)
        .where((nom) => nom.startsWith('poc_orientation_fiche_'))
        .map((nom) => nom.replaceAll('.json', ''));
    for (final fichier in fichiers) {
      expect(phraseDuMetier(_fiche(fichier)), isNotEmpty, reason: fichier);
    }
  });
}
