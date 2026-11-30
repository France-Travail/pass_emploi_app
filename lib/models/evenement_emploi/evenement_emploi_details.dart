import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_modalite.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_places.dart';
import 'package:pass_emploi_app/utils/string_extensions.dart';

class EvenementEmploiDetails extends Equatable {
  final String id;
  final String? ville;
  final String? codePostal;
  final String? description;
  final String? titre;
  final String? typeEvenement;
  final DateTime dateTimeDebut;
  final DateTime dateTimeFin;
  final String? url;
  // Déjà renvoyés par notre API.
  final List<EvenementEmploiModalite> modalites;
  final String? deroulement;
  final double? latitude;
  final double? longitude;
  final EvenementEmploiPlaces? places;
  // POC événements : notre API ne les transmet pas encore ; seule la démo les remplit.
  final List<String> publics;
  final List<String> objectifs;
  final List<String> benefices;
  final List<String> operations;
  final String? organisateur;
  final String? etablissement;
  final List<EvenementEmploiIntervenant> intervenants;
  final List<EvenementEmploiOffreLiee> offres;
  final List<EvenementEmploiSession> sessions;

  EvenementEmploiDetails({
    required this.id,
    required this.ville,
    required this.codePostal,
    required this.description,
    required this.titre,
    required this.typeEvenement,
    required this.dateTimeDebut,
    required this.dateTimeFin,
    required this.url,
    this.modalites = const [],
    this.deroulement,
    this.latitude,
    this.longitude,
    this.places,
    this.publics = const [],
    this.objectifs = const [],
    this.benefices = const [],
    this.operations = const [],
    this.organisateur,
    this.etablissement,
    this.intervenants = const [],
    this.offres = const [],
    this.sessions = const [],
  });

  factory EvenementEmploiDetails.fromJson(dynamic json) {
    return EvenementEmploiDetails(
      id: json['id'] as String,
      ville: json['ville'] as String?,
      codePostal: json['codePostal'] as String?,
      description: json['description'] as String?,
      titre: json['titre'] as String?,
      typeEvenement: json['typeEvenement'] as String?,
      dateTimeDebut: (json['dateTimeDebut'] as String).toDateTimeUtcOnLocalTimeZone(),
      dateTimeFin: (json['dateTimeFin'] as String).toDateTimeUtcOnLocalTimeZone(),
      url: json['url'] as String?,
      modalites: textes(json['modalites']).map(EvenementEmploiModalite.from).nonNulls.toList(),
      deroulement: _texte(json['deroulement']),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      places: EvenementEmploiPlaces.fromJson(json),
      publics: textes(json['publics']),
      objectifs: textes(json['objectifs']),
      benefices: textes(json['benefices']),
      operations: textes(json['operations']),
      organisateur: _texte(json['organisateur']),
      etablissement: _texte(json['etablissement']),
      intervenants: _liste(json['intervenants'], EvenementEmploiIntervenant.fromJson),
      offres: _liste(json['offres'], EvenementEmploiOffreLiee.fromJson),
      sessions: _liste(json['sessions'], EvenementEmploiSession.fromJson),
    );
  }

  @override
  List<Object?> get props => [
    id,
    ville,
    codePostal,
    description,
    titre,
    typeEvenement,
    dateTimeDebut,
    dateTimeFin,
    url,
    modalites,
    deroulement,
    latitude,
    longitude,
    places,
    publics,
    objectifs,
    benefices,
    operations,
    organisateur,
    etablissement,
    intervenants,
    offres,
    sessions,
  ];
}

class EvenementEmploiIntervenant extends Equatable {
  final String nom;
  final String? siteWeb;

  const EvenementEmploiIntervenant({required this.nom, this.siteWeb});

  static EvenementEmploiIntervenant? fromJson(dynamic json) {
    final nom = _texte(json['nom']);
    if (nom == null) return null;
    return EvenementEmploiIntervenant(nom: nom, siteWeb: _texte(json['siteWeb']));
  }

  @override
  List<Object?> get props => [nom, siteWeb];
}

class EvenementEmploiOffreLiee extends Equatable {
  final String id;
  final String titre;
  final String? entreprise;

  const EvenementEmploiOffreLiee({required this.id, required this.titre, this.entreprise});

  static EvenementEmploiOffreLiee? fromJson(dynamic json) {
    final id = _texte(json['id']);
    final titre = _texte(json['titre']);
    if (id == null || titre == null) return null;
    return EvenementEmploiOffreLiee(id: id, titre: titre, entreprise: _texte(json['entreprise']));
  }

  @override
  List<Object?> get props => [id, titre, entreprise];
}

class EvenementEmploiSession extends Equatable {
  final DateTime debut;
  final DateTime fin;
  final int? placesRestantes;

  const EvenementEmploiSession({required this.debut, required this.fin, this.placesRestantes});

  static EvenementEmploiSession? fromJson(dynamic json) {
    final debut = json['dateTimeDebut'];
    final fin = json['dateTimeFin'];
    if (debut is! String || fin is! String) return null;
    return EvenementEmploiSession(
      debut: debut.toDateTimeUtcOnLocalTimeZone(),
      fin: fin.toDateTimeUtcOnLocalTimeZone(),
      placesRestantes: (json['placesRestantes'] as num?)?.toInt(),
    );
  }

  @override
  List<Object?> get props => [debut, fin, placesRestantes];
}

String? _texte(dynamic valeur) {
  if (valeur is! String) return null;
  final texte = valeur.trim();
  return texte.isEmpty ? null : texte;
}

List<T> _liste<T extends Object>(dynamic json, T? Function(dynamic) lire) {
  if (json is! List) return const [];
  return json.map<T?>(lire).nonNulls.toList();
}
