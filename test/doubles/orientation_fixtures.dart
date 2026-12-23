import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';

PropositionMetier mockPropositionMetier({
  String id = "proposition-1",
  int ordre = 1,
  String codeRome = "D1102",
  String libelle = "Boulanger / Boulangère",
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
    codeRome: codeRome,
    libelle: libelle,
    definition: definition,
    accesEmploi: accesEmploi,
    contextesTravail: contextesTravail,
    raisons: raisons,
    lienMetierScope: "https://candidat.francetravail.fr/metierscope/fiche-metier/$codeRome",
  );
}

PropositionMetier mockPropositionMetierDetaillee({String id = "proposition-1", int ordre = 1}) {
  return mockPropositionMetier(
    id: id,
    ordre: ordre,
    definition:
        "Le Boulanger fabrique et vend du pain, des viennoiseries et des pâtisseries dans une boutique artisanale.\n"
        "Pétrit, façonne et laisse reposer les pâtes selon les recettes de la maison, en respectant les temps de pousse.\n"
        "Surveille la cuisson des produits dans le four à sole et sort les fournées à l'heure prévue pour les clients.\n"
        "Accueille les clients, conseille sur les produits du jour et encaisse les achats en boutique le matin.\n"
        "Commande les matières premières, contrôle leur qualité et entretient le matériel ainsi que le fournil.",
    contextesTravail: const [
      ContexteTravail(
        categorie: CategorieContexteTravail.horaireEtDureeTravail,
        libelle: "Travail de nuit ou très tôt le matin",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.horaireEtDureeTravail,
        libelle: "Travail les week-ends et les jours fériés",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.horaireEtDureeTravail,
        libelle: "Horaires irréguliers selon la saison",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.conditionsTravail,
        libelle: "Port et manipulation de charges lourdes ou encombrantes",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.conditionsTravail,
        libelle: "Station debout prolongée pendant toute la journée",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.conditionsTravail,
        libelle: "Exposition à la chaleur du four et à la farine",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.conditionsTravail,
        libelle: "Gestes répétitifs et postures contraignantes",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.typeStructureAccueil,
        libelle: "Boulangerie artisanale ou industrielle",
      ),
      ContexteTravail(
        categorie: CategorieContexteTravail.typeStructureAccueil,
        libelle: "Commerce de proximité et grande distribution",
      ),
    ],
  );
}

OrientationExploration mockOrientationExploration({
  String id = "exploration-1",
  int nombrePropositions = 3,
  bool detaillee = false,
}) {
  return OrientationExploration(
    id: id,
    propositions: [
      for (var ordre = 1; ordre <= nombrePropositions; ordre++)
        detaillee
            ? mockPropositionMetierDetaillee(id: "proposition-$ordre", ordre: ordre)
            : mockPropositionMetier(id: "proposition-$ordre", ordre: ordre),
    ],
  );
}
