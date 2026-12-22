import 'package:pass_emploi_app/models/orientation/orientation_question.dart';

class OrientationQuestionsRequestAction {}

class OrientationQuestionsLoadingAction {}

class OrientationQuestionsSuccessAction {
  final List<OrientationQuestion> questions;

  OrientationQuestionsSuccessAction(this.questions);
}

class OrientationQuestionsFailureAction {}
