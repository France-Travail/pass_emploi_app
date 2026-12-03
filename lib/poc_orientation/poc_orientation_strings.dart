import 'package:pass_emploi_app/poc_orientation/formations.dart';
import 'package:pass_emploi_app/poc_orientation/marche_travail.dart';
import 'package:pass_emploi_app/poc_orientation/pistes_pour_toi.dart';

class PocOrientationStrings {
  static String chargement = "Chargement";
  static String erreur = "Impossible de joindre le service. Vérifie ta connexion et réessaie.";
  static String reessayer = "Réessayer";

  static String formationsTitre = "Se former";
  static String formationsIntro =
      "Les diplômes du métier, et où te former près de chez toi : en alternance, en formation pour adultes ou en lycée.";
  static String formationsDiplomesTitre = "Les diplômes pour ce métier";
  static String formationsDiplomesAucun = "L’Onisep ne relie aucun diplôme à ce métier.";
  static String formationsDiplome(DiplomeOnisep diplome) => [
        diplome.type,
        diplome.duree,
        if (diplome.niveauSortie.isNotEmpty) "niveau ${diplome.niveauSortie}",
      ].where((morceau) => morceau.isNotEmpty).join(" · ");
  static String formationsAlternanceTitre = "En alternance près de chez toi";
  static String formationsAlternanceIntro = "Tu es payé pendant ta formation, avec un contrat dans une entreprise.";
  static String formationsAlternanceAucune = "Aucune formation en alternance trouvée près de chez toi pour ce métier.";
  static String formationsAlternanceDetail(FormationAlternance formation) => [
        formation.ville,
        if (formation.distanceKm case final distance?) "${distance.toStringAsFixed(1).replaceAll('.', ',')} km",
        if (formation.dureeAnnees case final duree? when duree.isNotEmpty) duree == "1" ? "1 an" : "$duree ans",
      ].where((morceau) => morceau.isNotEmpty).join(" · ");
  static String formationsEcrireCfa = "Écrire au CFA";
  static String formationsEnSavoirPlus = "En savoir plus";
  static String formationsContinuesTitre = "Formations pour adultes et demandeurs d’emploi";
  static String formationsContinuesIntro = "Formations du catalogue Mon Compte Formation, finançables avec le CPF.";
  static String formationsContinuesAucune = "Aucune formation pour adultes trouvée dans ton département pour ce métier.";
  static String formationsContinueDetail(FormationContinue formation, String Function(int) nombre) => [
        if (formation.heures case final heures? when heures > 0) "${nombre(heures)} h",
        if (formation.coutEuros case final cout? when cout > 0) "environ ${nombre(cout)} €",
        if (formation.sessions case final sessions? when sessions > 0) sessions > 1 ? "$sessions sessions" : "1 session",
        if (formation.aDistance) "à distance possible",
      ].join(" · ");
  static String formationsInserJeunesTitre = "Ce que deviennent les élèves";
  static String formationsInserJeunesIntro =
      "Les lycées professionnels et les CFA du CAP au BTS, avec la part de jeunes en emploi 6 mois après.";
  static String formationsVoirPlus(int nombre) => nombre > 1 ? "Voir les $nombre autres" : "Voir l’autre";
  static String formationsSourceOnisep = "Source : Onisep (licence ODbL).";
  static String formationsSourceAlternance = "Source : catalogue des formations en apprentissage (Réseau des Carif-Oref).";
  static String formationsSourceContinues = "Source : Mon Compte Formation (Caisse des Dépôts).";
  static String formationsDemo = "Démo : formations relevées le 24/11/2026 autour de Lille.";
  static String formationsDemoInserJeunes = "Démo : résultats InserJeunes du boulanger en Seine-Maritime.";

  static String formationsLieu = "Où ?";
  static String formationsLieuAide = "Ville ou département";
  static String formationsChoisirLieu = "Choisis une ville ou un département pour voir les formations près de chez toi.";
  static String formationsToutLeTerritoire = "Chercher dans toute la France";
  static String formationsAucune =
      "Aucune formation trouvée près de chez toi pour ce métier. InserJeunes ne suit que le lycée professionnel et l’apprentissage : regarde aussi les liens de la fiche métier.";
  static String formationsApprentissage = "En apprentissage";
  static String formationsLyceePro = "En lycée professionnel";
  static String formationsEmploi(int pourcentage) =>
      "$pourcentage % en emploi 6 mois après, parmi ceux qui arrêtent leurs études";
  static String formationsPoursuite(int pourcentage) => "$pourcentage % continuent leurs études";
  static String formationsNonPublie = "Résultats non publiés : trop peu d’élèves";
  static String formationsSource(String annee) =>
      "Source : InserJeunes (ministère de l’Éducation nationale et Dares), sortants $annee. Formations trouvées par mots-clés du métier : à vérifier.";

  static String caRecrute = "Ça recrute près de chez toi";

  static String raisonConseiller = "Ton conseiller te le suggère";
  static String raisonFranceTravail = "Tu l’as indiqué à France Travail";
  static String raisonParcoursDetail(String intitule, int? mois) => mois == null ? intitule : "$intitule, $mois mois";
  static String raisonParcours(String detail) => "Ton parcours France Travail : $detail";
  static String raisonQuestionnaire(String domaine) => "Tu as écrit « $domaine » dans ton questionnaire";
  static String raisonFavori(int nombre) => nombre > 1 ? "Tu as mis $nombre offres en favori" : "Tu as mis une offre en favori";
  static String raisonRecherche(int nombre) =>
      nombre > 1 ? "Tu as enregistré $nombre recherches" : "Tu as enregistré une recherche";
  static String raisonDiagoriente = "Tu l’avais aimé sur Diagoriente";
  static String raisonProche(String metiers) => "Proche de « $metiers », qui te tente";

  static String presTitre = "Près de chez toi";
  static String presTerritoire(String ville, String territoire) => "Autour de $ville ($territoire)";
  static String presOffres(String nombre) => "$nombre offres d’emploi en un an";
  static String presDemandeurs(String nombre) => "$nombre demandeurs d’emploi cherchent ce métier";
  static String presCdi(int pourcentage) => "$pourcentage % des embauches se font en CDI";
  static String presSalaire(String min, String max) => "Salaire proposé : souvent entre $min € et $max € brut par mois";
  static String presAcces(int pourcentage) =>
      "$pourcentage % des demandeurs d’emploi de ce métier retrouvent un emploi en moins de 6 mois";
  static String presDifficulte(DifficulteRecrutement difficulte) => switch (difficulte) {
        DifficulteRecrutement.tresFaible ||
        DifficulteRecrutement.faible =>
          "Les entreprises trouvent facilement des candidats : il faudra te démarquer.",
        DifficulteRecrutement.moyenne => "Les entreprises ont parfois du mal à recruter.",
        DifficulteRecrutement.elevee ||
        DifficulteRecrutement.tresElevee =>
          "Les entreprises ont du mal à recruter : c’est une vraie opportunité.",
      };
  static String presOrigines(List<String> origines) =>
      "Surtout à cause ${origines.map(_origineLisible).join(" et ")}.";
  static String _origineLisible(String origine) => switch (origine) {
        "Conditions de travail" => "des conditions de travail",
        "Lien formation - métier" => "de la formation demandée",
        "Intensité d'embauche" => "des nombreux postes à pourvoir",
        "Manque de main d'oeuvre" => "du manque de candidats",
        "Attractivité Salariale" => "des salaires",
        "Inadéquation géographique" => "de la distance entre les emplois et les candidats",
        "Durabilité de l'emploi" => "des contrats souvent courts",
        _ => "de : ${origine.toLowerCase()}",
      };
  static String presVoirDataEmploi = "Voir tous les chiffres sur Data Emploi";
  static String presSansChiffres = "Regarde si ce métier recrute près de chez toi, avec les chiffres de France Travail.";
  static String presSource(String periode, String territoire) =>
      "Source : France Travail, Data Emploi (offres et demandeurs : $periode), $territoire.";
  static String presDemo = "Démo : chiffres relevés sur Data Emploi en novembre 2026.";

  static String origine(SourcePiste source) => switch (source) {
    SourcePiste.conseiller => "des conseils de ton conseiller",
    SourcePiste.franceTravail => "de ce que tu as dit à France Travail",
    SourcePiste.parcoursFranceTravail => "de ton parcours France Travail",
    SourcePiste.questionnaire => "de ton questionnaire",
    SourcePiste.test => "de ton test",
    SourcePiste.centresInteret => "de tes centres d’intérêt",
    SourcePiste.favori => "de tes favoris",
    SourcePiste.recherche => "de tes recherches",
    SourcePiste.diagoriente => "de Diagoriente",
    SourcePiste.metierProche => "des voisins de tes pistes",
  };
}
