import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';

class ChangementProfilState extends Equatable {
  final ChangementProfil? aAnnoncer;

  ChangementProfilState({this.aAnnoncer});

  @override
  List<Object?> get props => [aAnnoncer];
}
