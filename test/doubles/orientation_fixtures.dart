import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

PropositionMetier mockPropositionMetier({
  String id = "proposition-1",
  int ordre = 1,
  String definition = "Le Boulanger fabrique le pain.\nPrépare les pâtes.\nSurveille la cuisson.\nFaçonne les pâtons.",
  String? accesEmploi = "Cet emploi est accessible avec un CAP Boulanger.",
  List<ContexteTravail> contextesTravail = const [
    ContexteTravail(categorie: CategorieContexteTravail.horaireEtDureeTravail, libelle: "Travail de nuit"),
    ContexteTravail(
      categorie: CategorieContexteTravail.conditionsTravail,
      libelle: "Port et manipulation de charges lourdes ou encombrantes",
    ),
    ContexteTravail(categorie: CategorieContexteTravail.typeStructureAccueil, libelle: "Commerce de proximité"),
  ],
  List<RaisonProposition> raisons = const [RaisonProposition(codeCentreInteret: "27", libelle: "Cuisiner")],
}) {
  return PropositionMetier(
    id: id,
    ordre: ordre,
    codeRome: "D1102",
    libelle: "Boulanger / Boulangère",
    definition: definition,
    accesEmploi: accesEmploi,
    contextesTravail: contextesTravail,
    raisons: raisons,
    lienMetierScope: "https://candidat.francetravail.fr/metierscope/fiche-metier/D1102",
  );
}

OrientationExploration mockOrientationExploration({int nombrePropositions = 3}) {
  return OrientationExploration(
    id: "exploration-1",
    propositions: [
      for (var ordre = 1; ordre <= nombrePropositions; ordre++)
        mockPropositionMetier(id: "proposition-$ordre", ordre: ordre),
    ],
  );
}
