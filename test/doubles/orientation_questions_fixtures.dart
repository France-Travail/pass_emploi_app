import 'package:pass_emploi_app/models/orientation/orientation_question.dart';

const pastilleCuisiner = OrientationPastille(codeCentreInteret: "27", libelle: "Cuisiner");
const pastilleMains = OrientationPastille(codeCentreInteret: "14", libelle: "Travailler de mes mains");
const pastilleAnimaux = OrientationPastille(codeCentreInteret: "17", libelle: "M'occuper d'animaux");
const pastilleNature = OrientationPastille(codeCentreInteret: "9", libelle: "Être dans la nature");
const pastilleVoyages = OrientationPastille(codeCentreInteret: "16", libelle: "Les voyages");

OrientationQuestionnaire mockOrientationQuestionnaire({int minimumChoices = 3}) =>
    OrientationQuestionnaire(nbMinimumChoix: minimumChoices, questions: mockOrientationQuestions());

List<OrientationQuestion> mockOrientationQuestions() => const [
  OrientationQuestion(
    code: "AIMES_FAIRE",
    titre: "Qu'est-ce que tu aimes faire ?",
    pastilles: [pastilleCuisiner, pastilleMains],
  ),
  OrientationQuestion(
    code: "COMPTE_POUR_TOI",
    titre: "Qu'est-ce qui compte pour toi ?",
    pastilles: [pastilleAnimaux, pastilleNature],
  ),
  OrientationQuestion(
    code: "T_ATTIRE",
    titre: "Qu'est-ce qui t'attire ?",
    pastilles: [pastilleVoyages],
  ),
];
