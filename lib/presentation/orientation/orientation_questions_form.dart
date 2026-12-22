import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class OrientationQuestionsForm extends Equatable {
  final OrientationQuestionnaire questionnaire;
  final int stepIndex;
  final Set<String> selectedCodes;

  const OrientationQuestionsForm(this.questionnaire, {this.stepIndex = 0, this.selectedCodes = const {}});

  List<OrientationQuestion> get questions => questionnaire.questions;

  int get minimumChoices => questionnaire.nbMinimumChoix;

  OrientationQuestion get question => questions[stepIndex];

  int get stepNumber => stepIndex + 1;

  int get stepsCount => questions.length;

  bool get isFirstStep => stepIndex == 0;

  bool get isLastStep => stepIndex == questions.length - 1;

  String? get nextStepTitle => isLastStep ? null : questions[stepIndex + 1].titre;

  int get selectedCount => selectedCodes.length;

  bool get hasEnoughChoices => selectedCount >= minimumChoices;

  String get compteurLabel => hasEnoughChoices
      ? Strings.orientationQuestionsCompteurSuffisant(selectedCount)
      : Strings.orientationQuestionsCompteurInsuffisant(selectedCount, minimumChoices);

  String get primaryLabel =>
      isLastStep ? Strings.orientationQuestionsVoirLesMetiers : Strings.orientationQuestionsContinuer;

  bool get isPrimaryEnabled => !isLastStep || hasEnoughChoices;

  /// Les codes choisis, dans l'ordre où le jeune les a choisis.
  List<String> get codesCentreInteret => selectedCodes.toList();

  bool isSelected(OrientationPastille pastille) => selectedCodes.contains(pastille.codeCentreInteret);

  OrientationQuestionsForm toggle(OrientationPastille pastille) {
    final code = pastille.codeCentreInteret;
    final codes = selectedCodes.contains(code) ? ({...selectedCodes}..remove(code)) : {...selectedCodes, code};
    return OrientationQuestionsForm(questionnaire, stepIndex: stepIndex, selectedCodes: codes);
  }

  OrientationQuestionsForm next() {
    if (isLastStep) return this;
    return OrientationQuestionsForm(questionnaire, stepIndex: stepIndex + 1, selectedCodes: selectedCodes);
  }

  OrientationQuestionsForm previous() {
    if (isFirstStep) return this;
    return OrientationQuestionsForm(questionnaire, stepIndex: stepIndex - 1, selectedCodes: selectedCodes);
  }

  @override
  List<Object?> get props => [questionnaire, stepIndex, selectedCodes];
}
