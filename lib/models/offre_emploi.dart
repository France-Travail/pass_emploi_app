import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class OffreEmploi extends Equatable {
  final String id;
  final String title;
  final String? companyName;
  final String contractType;
  final bool isAlternance;
  final String? location;
  final String? duration;
  final Origin? origin;
  // POC offres d'emploi : champs que l'API France Travail renvoie déjà, absents de notre API pour l'instant
  // (seul le mode démo du POC les fournit).
  final String? contractTypeLabel;
  final DateTime? publicationDate;
  final bool? debutantAccepte;

  OffreEmploi({
    required this.id,
    required this.title,
    required this.companyName,
    required this.contractType,
    required this.isAlternance,
    required this.location,
    required this.duration,
    required this.origin,
    this.contractTypeLabel,
    this.publicationDate,
    this.debutantAccepte,
  });

  factory OffreEmploi.fromJson(dynamic json) {
    return OffreEmploi(
      id: json["id"] as String,
      title: json["titre"] as String,
      companyName: json["nomEntreprise"] as String?,
      contractType: json["typeContrat"] as String,
      isAlternance: json['alternance'] as bool,
      location: _getLocation(json),
      duration: json["duree"] as String?,
      origin: Origin.fromJson(json),
      contractTypeLabel: json["typeContratLibelle"] as String?,
      publicationDate: json["dateCreation"] is String ? DateTime.tryParse(json["dateCreation"] as String)?.toLocal() : null,
      debutantAccepte: json["debutantAccepte"] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "titre": title,
      "nomEntreprise": companyName,
      "typeContrat": contractType,
      "alternance": isAlternance,
      "localisation": {"nom": location},
      "duree": duration,
      if (origin != null) "origine": origin!.toJson(),
      if (contractTypeLabel != null) "typeContratLibelle": contractTypeLabel,
      if (publicationDate != null) "dateCreation": publicationDate!.toUtc().toIso8601String(),
      if (debutantAccepte != null) "debutantAccepte": debutantAccepte,
    };
  }

  @override
  List<Object?> get props => [
        id,
        title,
        companyName,
        contractType,
        isAlternance,
        location,
        duration,
        origin,
        contractTypeLabel,
        publicationDate,
        debutantAccepte,
      ];
}

sealed class Origin extends Equatable {
  static Origin? fromJson(dynamic json) {
    final origin = json["origine"];
    if (origin == null) return null;
    if (origin["nom"] == Strings.franceTravail) return FranceTravailOrigin();
    return PartenaireOrigin(
      name: origin["nom"] as String,
      logoUrl: origin["logo"] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return switch (this) {
      FranceTravailOrigin() => {"nom": Strings.franceTravail},
      final PartenaireOrigin origin => {"nom": origin.name, "logo": origin.logoUrl},
    };
  }
}

class PartenaireOrigin extends Origin {
  final String name;
  final String logoUrl;

  PartenaireOrigin({required this.name, required this.logoUrl});

  @override
  List<Object?> get props => [name, logoUrl];
}

class FranceTravailOrigin extends Origin {
  @override
  List<Object?> get props => [];
}

String? _getLocation(dynamic json) {
  final nom = (json["localisation"]["nom"] as String?);
  if (nom == null || nom.isEmpty) {
    return null;
  } else {
    return nom;
  }
}
