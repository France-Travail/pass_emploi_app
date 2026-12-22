import 'package:pass_emploi_app/models/orientation/orientation_question.dart';

class OrientationQuestionsRequestAction {}

class OrientationQuestionsLoadingAction {}

class OrientationQuestionsSuccessAction {
  final OrientationQuestionnaire questionnaire;

  OrientationQuestionsSuccessAction(this.questionnaire);
}

class OrientationQuestionsFailureAction {}
