import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_modalite.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_type.dart';
import 'package:pass_emploi_app/poc_evenements/filtres_poc_evenements.dart';

class EvenementEmploiFiltresRecherche extends Equatable {
  final EvenementEmploiType? type;
  final List<EvenementEmploiModalite>? modalites;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  // POC événements : filtres proposés seulement en mode démo (notre API ne les connaît pas encore).
  final int? rayon;
  final List<PublicEvenement>? publics;
  final List<ObjectifEvenement>? objectifs;

  EvenementEmploiFiltresRecherche._({
    this.type,
    this.modalites,
    this.dateDebut,
    this.dateFin,
    this.rayon,
    this.publics,
    this.objectifs,
  });

  factory EvenementEmploiFiltresRecherche.withFiltres({
    EvenementEmploiType? type,
    List<EvenementEmploiModalite>? modalites,
    DateTime? dateDebut,
    DateTime? dateFin,
    int? rayon,
    List<PublicEvenement>? publics,
    List<ObjectifEvenement>? objectifs,
  }) {
    return EvenementEmploiFiltresRecherche._(
      type: type,
      modalites: modalites,
      dateDebut: dateDebut,
      dateFin: dateFin,
      rayon: rayon,
      publics: publics,
      objectifs: objectifs,
    );
  }

  factory EvenementEmploiFiltresRecherche.noFiltre() {
    return EvenementEmploiFiltresRecherche._(
      type: null,
      modalites: null,
      dateDebut: null,
      dateFin: null,
    );
  }

  @override
  List<Object?> get props => [type, modalites, dateDebut, dateFin, rayon, publics, objectifs];
}
