import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';
import 'package:pass_emploi_app/ui/strings.dart';

const orientationMinimumChoix = 3;

class OrientationQuestionsForm extends Equatable {
  final List<OrientationQuestion> questions;
  final int stepIndex;
  final Set<String> selectedCodes;

  const OrientationQuestionsForm(this.questions, {this.stepIndex = 0, this.selectedCodes = const {}});

  OrientationQuestion get question => questions[stepIndex];

  int get stepNumber => stepIndex + 1;

  int get stepsCount => questions.length;

  bool get isFirstStep => stepIndex == 0;

  bool get isLastStep => stepIndex == questions.length - 1;

  String? get nextStepTitle => isLastStep ? null : questions[stepIndex + 1].titre;

  int get selectedCount => selectedCodes.length;

  bool get hasEnoughChoices => selectedCount >= orientationMinimumChoix;

  String get compteurLabel => hasEnoughChoices
      ? Strings.orientationQuestionsCompteurSuffisant(selectedCount)
      : Strings.orientationQuestionsCompteurInsuffisant(selectedCount, orientationMinimumChoix);

  String get primaryLabel =>
      isLastStep ? Strings.orientationQuestionsVoirLesMetiers : Strings.orientationQuestionsContinuer;

  bool get isPrimaryEnabled => !isLastStep || hasEnoughChoices;

  List<String> get codesCentreInteret => [
    for (final question in questions)
      for (final pastille in question.pastilles)
        if (selectedCodes.contains(pastille.codeCentreInteret)) pastille.codeCentreInteret,
  ];

  bool isSelected(OrientationPastille pastille) => selectedCodes.contains(pastille.codeCentreInteret);

  OrientationQuestionsForm toggle(OrientationPastille pastille) {
    final code = pastille.codeCentreInteret;
    final codes = selectedCodes.contains(code) ? ({...selectedCodes}..remove(code)) : {...selectedCodes, code};
    return OrientationQuestionsForm(questions, stepIndex: stepIndex, selectedCodes: codes);
  }

  OrientationQuestionsForm next() {
    if (isLastStep) return this;
    return OrientationQuestionsForm(questions, stepIndex: stepIndex + 1, selectedCodes: selectedCodes);
  }

  OrientationQuestionsForm previous() {
    if (isFirstStep) return this;
    return OrientationQuestionsForm(questions, stepIndex: stepIndex - 1, selectedCodes: selectedCodes);
  }

  @override
  List<Object?> get props => [questions, stepIndex, selectedCodes];
}
