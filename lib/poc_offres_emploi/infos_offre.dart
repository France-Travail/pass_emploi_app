import 'package:equatable/equatable.dart';

/// Informations de la fiche d'une offre que l'API Offres d'emploi de France Travail renvoie déjà,
/// et que la fiche de l'app n'affichait pas. Notre API transmet la fiche brute : rien à changer côté serveur.
class PocInfosOffre extends Equatable {
  final DateTime? datePublication;
  final DateTime? dateActualisation;
  final List<String> conditionsExercice;
  final String? deplacements;
  final List<String> avantages;
  final String? salaireCommentaire;
  final int? nombrePostes;
  final String? secteur;
  final String? taille;
  final String? metierCode;
  final String? metierLibelle;
  final String? lieuLibelle;
  final String? communeCode;
  final String? codePostal;
  final double? latitude;
  final double? longitude;

  const PocInfosOffre({
    this.datePublication,
    this.dateActualisation,
    this.conditionsExercice = const [],
    this.deplacements,
    this.avantages = const [],
    this.salaireCommentaire,
    this.nombrePostes,
    this.secteur,
    this.taille,
    this.metierCode,
    this.metierLibelle,
    this.lieuLibelle,
    this.communeCode,
    this.codePostal,
    this.latitude,
    this.longitude,
  });

  factory PocInfosOffre.fromJson(Map<String, dynamic> json) {
    final salaire = json['salaire'] as Map<String, dynamic>?;
    final contexte = json['contexteTravail'] as Map<String, dynamic>?;
    final lieu = json['lieuTravail'] as Map<String, dynamic>?;
    return PocInfosOffre(
      datePublication: _date(json['dateCreation']),
      dateActualisation: _date(json['dateActualisation']),
      conditionsExercice: _textes(contexte?['conditionsExercice']),
      deplacements: _texte(json['deplacementLibelle']),
      avantages: _avantages(salaire),
      salaireCommentaire: _texte(salaire?['libelle']) == null ? _texte(salaire?['commentaire']) : null,
      nombrePostes: (json['nombrePostes'] as num?)?.toInt(),
      secteur: _texte(json['secteurActiviteLibelle']),
      taille: _texte(json['trancheEffectifEtab']),
      metierCode: _texte(json['romeCode']),
      metierLibelle: _texte(json['romeLibelle']),
      lieuLibelle: _texte(lieu?['libelle']),
      communeCode: _texte(lieu?['commune']),
      codePostal: _texte(lieu?['codePostal']),
      latitude: (lieu?['latitude'] as num?)?.toDouble(),
      longitude: (lieu?['longitude'] as num?)?.toDouble(),
    );
  }

  /// Une ligne « Conditions de travail » au moins. Un seul poste à pourvoir n'est pas une information.
  bool get aDesConditions =>
      conditionsExercice.isNotEmpty ||
      deplacements != null ||
      avantages.isNotEmpty ||
      salaireCommentaire != null ||
      (nombrePostes ?? 0) > 1;

  @override
  List<Object?> get props => [
        datePublication,
        dateActualisation,
        conditionsExercice,
        deplacements,
        avantages,
        salaireCommentaire,
        nombrePostes,
        secteur,
        taille,
        metierCode,
        metierLibelle,
        lieuLibelle,
        communeCode,
        codePostal,
        latitude,
        longitude,
      ];
}

DateTime? _date(dynamic valeur) => valeur is String ? DateTime.tryParse(valeur)?.toLocal() : null;

String? _texte(dynamic valeur) {
  if (valeur is! String) return null;
  final texte = valeur.replaceAll('\n', ' ').trim();
  return texte.isEmpty ? null : texte;
}

List<String> _textes(dynamic valeurs) {
  if (valeurs is! List) return const [];
  return valeurs.map(_texte).whereType<String>().toList();
}

// Avantages saisis par l'employeur : la liste de France Travail, puis les compléments libres, sans doublon.
List<String> _avantages(Map<String, dynamic>? salaire) {
  if (salaire == null) return const [];
  final avantages = <String>[];
  final liste = salaire['listeComplements'];
  if (liste is List) {
    for (final complement in liste) {
      final libelle = complement is Map ? _texte(complement['libelle']) : null;
      if (libelle != null) avantages.add(libelle);
    }
  }
  for (final cle in ['complement1', 'complement2']) {
    final complement = _texte(salaire[cle]);
    if (complement != null) avantages.add(complement);
  }
  return avantages.toSet().toList();
}
