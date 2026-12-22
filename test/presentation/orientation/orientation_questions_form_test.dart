import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_questions_form.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/orientation_questions_fixtures.dart';

void main() {
  OrientationQuestionsForm formAtLastStep() => OrientationQuestionsForm(mockOrientationQuestionnaire()).next().next();

  group('étapes', () {
    test('commence à la première étape sur 3, avec le titre de la suivante', () {
      final form = OrientationQuestionsForm(mockOrientationQuestionnaire());

      expect(form.stepNumber, 1);
      expect(form.stepsCount, 3);
      expect(form.isFirstStep, isTrue);
      expect(form.question.titre, "Qu'est-ce que tu aimes faire ?");
      expect(form.nextStepTitle, "Qu'est-ce qui compte pour toi ?");
    });

    test('on avance sans aucun choix', () {
      final form = OrientationQuestionsForm(mockOrientationQuestionnaire());

      expect(form.isPrimaryEnabled, isTrue);
      expect(form.primaryLabel, Strings.orientationQuestionsContinuer);
      expect(form.next().stepNumber, 2);
    });

    test('la dernière étape n’a pas d’étape suivante et propose de voir les métiers', () {
      final form = formAtLastStep();

      expect(form.isLastStep, isTrue);
      expect(form.nextStepTitle, isNull);
      expect(form.primaryLabel, Strings.orientationQuestionsVoirLesMetiers);
      expect(form.next(), form);
    });

    test('revenir en arrière garde les choix, et ne va pas avant la première étape', () {
      final form = OrientationQuestionsForm(mockOrientationQuestionnaire()).toggle(pastilleCuisiner).next();

      final previous = form.previous();

      expect(previous.stepNumber, 1);
      expect(previous.isSelected(pastilleCuisiner), isTrue);
      expect(previous.previous(), previous);
    });
  });

  group('choix', () {
    test('un second appui désélectionne la pastille', () {
      final form = OrientationQuestionsForm(mockOrientationQuestionnaire()).toggle(pastilleCuisiner);

      expect(form.isSelected(pastilleCuisiner), isTrue);
      expect(form.toggle(pastilleCuisiner).isSelected(pastilleCuisiner), isFalse);
    });

    test('le compteur additionne les choix de toutes les étapes', () {
      final form = OrientationQuestionsForm(
        mockOrientationQuestionnaire(),
      ).toggle(pastilleCuisiner).next().toggle(pastilleAnimaux);

      expect(form.selectedCount, 2);
      expect(form.compteurLabel, Strings.orientationQuestionsCompteurInsuffisant(2, 3));
    });

    test('le seuil vient du questionnaire', () {
      final form = OrientationQuestionsForm(
        mockOrientationQuestionnaire(minimumChoices: 4),
      ).toggle(pastilleCuisiner).toggle(pastilleMains).toggle(pastilleAnimaux);

      expect(form.hasEnoughChoices, isFalse);
      expect(form.compteurLabel, Strings.orientationQuestionsCompteurInsuffisant(3, 4));
    });

    test('à 3 choix, le compteur dit que c’est bon', () {
      final form = OrientationQuestionsForm(
        mockOrientationQuestionnaire(),
      ).toggle(pastilleCuisiner).toggle(pastilleMains).toggle(pastilleAnimaux);

      expect(form.hasEnoughChoices, isTrue);
      expect(form.compteurLabel, Strings.orientationQuestionsCompteurSuffisant(3));
    });
  });

  group('voir les métiers', () {
    test('désactivé sous 3 choix au total', () {
      final form = formAtLastStep().toggle(pastilleCuisiner).toggle(pastilleVoyages);

      expect(form.isPrimaryEnabled, isFalse);
    });

    test('activé dès 2 choix quand le questionnaire n’en demande que 2', () {
      final form = OrientationQuestionsForm(
        mockOrientationQuestionnaire(minimumChoices: 2),
      ).next().next().toggle(pastilleCuisiner).toggle(pastilleVoyages);

      expect(form.isPrimaryEnabled, isTrue);
    });

    test('désactivé à 3 choix quand le questionnaire en demande 4', () {
      final form = OrientationQuestionsForm(
        mockOrientationQuestionnaire(minimumChoices: 4),
      ).next().next().toggle(pastilleCuisiner).toggle(pastilleMains).toggle(pastilleVoyages);

      expect(form.isPrimaryEnabled, isFalse);
    });

    test('activé dès 3 choix, même répartis sur plusieurs étapes', () {
      final form = OrientationQuestionsForm(
        mockOrientationQuestionnaire(),
      ).toggle(pastilleCuisiner).next().toggle(pastilleNature).next().toggle(pastilleVoyages);

      expect(form.isPrimaryEnabled, isTrue);
    });

    test('chaque code choisi est envoyé une fois, dans l’ordre de sélection', () {
      final form = formAtLastStep().toggle(pastilleVoyages).toggle(pastilleNature).toggle(pastilleCuisiner);

      expect(form.codesCentreInteret, ["16", "9", "27"]);
    });

    test('un choix décoché puis refait passe en dernier, sans doublon', () {
      final form = formAtLastStep()
          .toggle(pastilleCuisiner)
          .toggle(pastilleNature)
          .toggle(pastilleCuisiner)
          .toggle(pastilleCuisiner);

      expect(form.codesCentreInteret, ["9", "27"]);
    });
  });
}
