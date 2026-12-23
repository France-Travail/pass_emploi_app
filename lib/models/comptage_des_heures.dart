import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/utils/string_extensions.dart';

class ComptageDesHeures extends Equatable {
  final double nbHeuresDeclarees;
  final double nbHeuresValidees;
  final DateTime dateDerniereMiseAJour;

  ComptageDesHeures({
    required this.nbHeuresDeclarees,
    required this.nbHeuresValidees,
    required this.dateDerniereMiseAJour,
  });

  @override
  List<Object?> get props => [
    nbHeuresDeclarees,
    nbHeuresValidees,
    dateDerniereMiseAJour,
  ];

  factory ComptageDesHeures.fromJson(dynamic json) {
    final nbHeuresDeclarees = json['nbHeuresDeclarees'] as num;
    final nbHeuresValidees = json['nbHeuresValidees'] as num;
    final dateDerniereMiseAJour = (json['dateDerniereMiseAJour'] as String).toDateTimeUtcOnLocalTimeZone();
    return ComptageDesHeures(
      nbHeuresDeclarees: nbHeuresDeclarees.toDouble(),
      nbHeuresValidees: nbHeuresValidees.toDouble(),
      dateDerniereMiseAJour: dateDerniereMiseAJour,
    );
  }
}

/// Lundi de la semaine de [date] (« 2026-11-30 ») : le compteur repart à zéro chaque lundi.
String semaineCompteur(DateTime date) {
  final lundi = DateTime(date.year, date.month, date.day - (date.weekday - 1));
  return '${lundi.year}-${lundi.month.toString().padLeft(2, '0')}-${lundi.day.toString().padLeft(2, '0')}';
}
