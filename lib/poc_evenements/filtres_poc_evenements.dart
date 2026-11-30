import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_type.dart';
import 'package:pass_emploi_app/models/evenement_emploi/secteur_activite.dart';
import 'package:pass_emploi_app/repositories/evenement_emploi/evenement_emploi_repository.dart';

// Filtres du POC « événements », proposés seulement en mode démo : notre API ne les transmet pas encore à
// France Travail. Les codes sont ceux de l'API Mes évènements emploi (paramètres `publicCible` et `objectifs`),
// les libellés France Travail ceux qu'elle renvoie dans `publics` et `objectifs`.

const rayonParDefautKm = 10;

enum PublicEvenement {
  jeunes(1, "Jeunes", "Jeunes"),
  debutant(2, "Débutant(e) accepté(e)", "Débutant(e) accepté(e)"),
  sansDiplome(3, "Pas de diplôme exigé", "Pas de diplôme exigé"),
  handicap(5, "Personnes en situation de handicap", "Personnes en situation de handicap");

  const PublicEvenement(this.code, this.libelle, this.libelleFranceTravail);

  final int code;
  final String libelle;
  final String libelleFranceTravail;

  static PublicEvenement? fromCode(String code) => values.where((p) => p.code.toString() == code.trim()).firstOrNull;
}

enum ObjectifEvenement {
  recrutement(19, "Recrutement", "Recrutement"),
  recrutementSansCv(38, "Recrutement sans CV", "Recrutement sans CV"),
  decouverteMetier(20, "Découvrir un métier", "Découverte secteur / métier"),
  decouverteFormation(21, "Découvrir une formation", "Découverte formation"),
  sInformer(40, "S’informer", "S'informer"),
  sePreparer(39, "Se préparer", "Se préparer");

  const ObjectifEvenement(this.code, this.libelle, this.libelleFranceTravail);

  final int code;
  final String libelle;
  final String libelleFranceTravail;

  static ObjectifEvenement? fromCode(String code) => values.where((o) => o.code.toString() == code.trim()).firstOrNull;
}

String codesEnTexte(Iterable<int> codes) => codes.join(',');

/// Filtres de l'onglet « À distance ».
class PocFiltresADistance extends Equatable {
  final EvenementEmploiType? type;
  final SecteurActivite? secteur;
  final List<PublicEvenement> publics;
  final List<ObjectifEvenement> objectifs;

  const PocFiltresADistance({
    this.type,
    this.secteur,
    this.publics = const [],
    this.objectifs = const [],
  });

  int get nombre => (type != null ? 1 : 0) + (secteur != null ? 1 : 0) + publics.length + objectifs.length;

  Map<String, String> parametres() {
    return {
      if (type != null) 'typeEvenement': EvenementEmploiTypeQueryMapper().getQueryParamValue(type!),
      if (secteur != null) 'secteurActivite': SecteurActiviteQueryMapper().getQueryParamValue(secteur!),
      if (publics.isNotEmpty) 'publics': codesEnTexte(publics.map((p) => p.code)),
      if (objectifs.isNotEmpty) 'objectifs': codesEnTexte(objectifs.map((o) => o.code)),
    };
  }

  @override
  List<Object?> get props => [type, secteur, publics, objectifs];
}
