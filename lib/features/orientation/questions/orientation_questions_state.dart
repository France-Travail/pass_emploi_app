import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/orientation/orientation_question.dart';

sealed class OrientationQuestionsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class OrientationQuestionsNotInitializedState extends OrientationQuestionsState {}

class OrientationQuestionsLoadingState extends OrientationQuestionsState {}

class OrientationQuestionsFailureState extends OrientationQuestionsState {}

class OrientationQuestionsSuccessState extends OrientationQuestionsState {
  final List<OrientationQuestion> questions;

  OrientationQuestionsSuccessState(this.questions);

  @override
  List<Object?> get props => [questions];
}
