import 'package:equatable/equatable.dart';

class OrientationExploration extends Equatable {
  final String id;
  final List<PropositionMetier> propositions;

  const OrientationExploration({required this.id, required this.propositions});

  factory OrientationExploration.fromJson(Map<String, dynamic> json) {
    final propositions =
        (json["propositions"] as List<dynamic>)
            .map((proposition) => PropositionMetier.fromJson(proposition as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.ordre.compareTo(b.ordre));
    return OrientationExploration(id: json["id"] as String, propositions: propositions);
  }

  @override
  List<Object?> get props => [id, propositions];
}

class PropositionMetier extends Equatable {
  final String id;
  final int ordre;
  final String codeRome;
  final String libelle;
  final String definition;
  final String? accesEmploi;
  final List<ContexteTravail> contextesTravail;
  final List<RaisonProposition> raisons;
  final String? lienMetierScope;

  const PropositionMetier({
    required this.id,
    required this.ordre,
    required this.codeRome,
    required this.libelle,
    required this.definition,
    required this.accesEmploi,
    required this.contextesTravail,
    required this.raisons,
    required this.lienMetierScope,
  });

  factory PropositionMetier.fromJson(Map<String, dynamic> json) {
    return PropositionMetier(
      id: json["id"] as String,
      ordre: json["ordre"] as int,
      codeRome: json["codeRome"] as String,
      libelle: json["libelle"] as String,
      definition: json["definition"] as String? ?? "",
      accesEmploi: json["accesEmploi"] as String?,
      contextesTravail: (json["contextesTravail"] as List<dynamic>? ?? [])
          .map((contexte) => ContexteTravail.fromJson(contexte as Map<String, dynamic>))
          .toList(),
      raisons: (json["raisons"] as List<dynamic>? ?? [])
          .map((raison) => RaisonProposition.fromJson(raison as Map<String, dynamic>))
          .toList(),
      lienMetierScope: _httpsUrlOrNull(json["lienMetierScope"] as String?),
    );
  }

  static String? _httpsUrlOrNull(String? url) {
    final uri = url == null ? null : Uri.tryParse(url.trim());
    return uri != null && uri.scheme == "https" && uri.host.isNotEmpty ? uri.toString() : null;
  }

  @override
  List<Object?> get props => [
    id,
    ordre,
    codeRome,
    libelle,
    definition,
    accesEmploi,
    contextesTravail,
    raisons,
    lienMetierScope,
  ];
}

enum CategorieContexteTravail {
  horaireEtDureeTravail("HORAIRE_ET_DUREE_TRAVAIL"),
  conditionsTravail("CONDITIONS_TRAVAIL"),
  typeStructureAccueil("TYPE_STRUCTURE_ACCUEIL"),
  autre("");

  final String value;

  const CategorieContexteTravail(this.value);

  static CategorieContexteTravail fromString(String? value) {
    return CategorieContexteTravail.values.where((e) => e != autre && e.value == value).firstOrNull ?? autre;
  }
}

class ContexteTravail extends Equatable {
  final CategorieContexteTravail categorie;
  final String libelle;

  const ContexteTravail({required this.categorie, required this.libelle});

  factory ContexteTravail.fromJson(Map<String, dynamic> json) {
    return ContexteTravail(
      categorie: CategorieContexteTravail.fromString(json["categorie"] as String?),
      libelle: json["libelle"] as String,
    );
  }

  @override
  List<Object?> get props => [categorie, libelle];
}

class RaisonProposition extends Equatable {
  final String codeCentreInteret;
  final String libelle;

  const RaisonProposition({required this.codeCentreInteret, required this.libelle});

  factory RaisonProposition.fromJson(Map<String, dynamic> json) {
    return RaisonProposition(
      codeCentreInteret: json["codeCentreInteret"] as String,
      libelle: json["libelle"] as String,
    );
  }

  @override
  List<Object?> get props => [codeCentreInteret, libelle];
}

enum DecisionProposition {
  aime("AIME"),
  passe("PASSE");

  final String value;

  const DecisionProposition(this.value);
}
