import 'package:equatable/equatable.dart';

class OrientationQuestionnaire extends Equatable {
  final int nbMinimumChoix;
  final List<OrientationQuestion> questions;

  const OrientationQuestionnaire({required this.nbMinimumChoix, required this.questions});

  factory OrientationQuestionnaire.fromJson(dynamic json) {
    return OrientationQuestionnaire(
      nbMinimumChoix: json['nbMinimumChoix'] as int,
      questions: (json['questions'] as List).map(OrientationQuestion.fromJson).toList(),
    );
  }

  @override
  List<Object?> get props => [nbMinimumChoix, questions];
}

class OrientationQuestion extends Equatable {
  final String code;
  final String titre;
  final List<OrientationPastille> pastilles;

  const OrientationQuestion({required this.code, required this.titre, required this.pastilles});

  factory OrientationQuestion.fromJson(dynamic json) {
    return OrientationQuestion(
      code: json['code'] as String,
      titre: json['titre'] as String,
      pastilles: (json['pastilles'] as List).map(OrientationPastille.fromJson).toList(),
    );
  }

  @override
  List<Object?> get props => [code, titre, pastilles];
}

class OrientationPastille extends Equatable {
  final String codeCentreInteret;
  final String libelle;

  const OrientationPastille({required this.codeCentreInteret, required this.libelle});

  factory OrientationPastille.fromJson(dynamic json) {
    return OrientationPastille(
      codeCentreInteret: json['codeCentreInteret'] as String,
      libelle: json['libelle'] as String,
    );
  }

  @override
  List<Object?> get props => [codeCentreInteret, libelle];
}
