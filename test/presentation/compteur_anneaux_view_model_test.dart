import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/presentation/compteur_anneaux_view_model.dart';

void main() {
  group("paliers de la maquette, selon les heures validées", () {
    test("😶 de 0 à 4h, 🙂 de 5 à 11h, 😊 de 12 à 14h, 😃 à 15h, 🤩 au-delà", () {
      expect(PalierHeures.pour(0), PalierHeures.aucune);
      expect(PalierHeures.pour(0.5), PalierHeures.aucune);
      expect(PalierHeures.pour(4.99), PalierHeures.aucune);
      expect(PalierHeures.pour(5), PalierHeures.debut);
      expect(PalierHeures.pour(11.99), PalierHeures.debut);
      expect(PalierHeures.pour(12), PalierHeures.effort);
      expect(PalierHeures.pour(14.9), PalierHeures.effort);
      expect(PalierHeures.pour(15), PalierHeures.objectif);
      expect(PalierHeures.pour(15.5), PalierHeures.objectif);
      expect(PalierHeures.pour(16), PalierHeures.depasse);
    });

    test("emojis et messages", () {
      expect(PalierHeures.values.map((palier) => palier.emoji), ['😶', '🙂', '😊', '😃', '🤩']);
      expect(PalierHeures.values.map((palier) => palier.message), [
        'Commence tes actions\u00A0🚀',
        'Bon début, continue\u00A0💪',
        'Encore un petit effort\u00A0🌟',
        '🎉\u00A0Bravo 15h validées\u00A0!',
        'Objectif dépassé. Bravo\u00A0👏',
      ]);
    });
  });

  test('les annonces conservent les totaux finaux pendant le défilement', () {
    final vm = CompteurAnneauxViewModel(profil: 'A', modeDemo: false, heures: (1.5, 0.9));
    expect(vm.realisees.chiffre(0.7), '0h');
    expect(vm.realisees.libelle(0.7), 'réalisées');
    expect(vm.realisees.annonce, '1 heure réalisée');
    expect(vm.validees.annonce, '0 heures validées');
    vm.suivant();
    expect(vm.heures, (1.5, 0.9));
    expect(vm.actualiser((1.5, 0.9)), isFalse);
    expect(vm.actualiser((25, 15.8)), isTrue);
    expect(vm.palier, PalierHeures.objectif);
    expect(vm.validees.annonce, '15 heures validées');
  });

  test('la démo parcourt les quatre exemples puis revient aux heures à jour', () {
    final vm = CompteurAnneauxViewModel(profil: 'A', modeDemo: true, heures: (10, 8));
    expect(
      vm.annonceDemo('Objectif 15h', null),
      'Bon début, continue, 10 heures réalisées, 8 heures validées, Objectif 15h',
    );
    vm.suivant();
    expect(vm.actualiser((11, 9)), isFalse);
    expect(vm.heures, (14, 12));
    expect(
      vm.annonceDemo('Objectif 15h', '1 activité en cours de calcul'),
      'Encore un petit effort, 14 heures réalisées, 12 heures validées, Objectif 15h, 1 activité en cours de calcul',
    );
    for (final attendu in [(15, 15), (27, 25), (0, 0), (11, 9)]) {
      vm.suivant();
      expect(vm.heures, attendu);
    }
  });
}
