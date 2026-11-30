import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/poc_offres_emploi/poc_offres_emploi_strings.dart';

/// Tri des offres, tel que l'API Offres d'emploi de France Travail le propose (paramètre `sort`) :
/// 1 = date de création décroissante (ce que notre API impose aujourd'hui), 0 = pertinence, 2 = distance.
enum TriOffres {
  recentes(PocOffresEmploiStrings.trierRecentes),
  pertinentes(PocOffresEmploiStrings.trierPertinentes),
  proches(PocOffresEmploiStrings.trierProches);

  final String libelle;

  const TriOffres(this.libelle);

  static TriOffres? fromName(String? name) => TriOffres.values.where((tri) => tri.name == name).firstOrNull;
}

/// Valeurs acceptées par le paramètre `publieeDepuis` de l'API Offres d'emploi (en jours). Toute autre valeur : 400.
const List<int> publieeDepuisValeurs = [1, 3, 7, 14, 31];

/// Les 3 filtres du POC, tels que choisis dans l'écran des filtres.
class PocFiltresOffres extends Equatable {
  final TriOffres tri;
  final int? publieeDepuis;
  final bool sansDiplomeNiExperience;

  const PocFiltresOffres({this.tri = TriOffres.recentes, this.publieeDepuis, this.sansDiplomeNiExperience = false});

  @override
  List<Object?> get props => [tri, publieeDepuis, sansDiplomeNiExperience];
}
