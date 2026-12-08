import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

part 'referentiel_suggestions.g.dart';

// POC : l'API ne donne aucun nombre de suggestions avant de les créer. Le bouton « Continuer · N suggestions » du
// questionnaire les compte donc dans l'app, avec les règles de l'API (filtrerSolutionsEligibles, puis un objectif par
// objectif et par frein coché) appliquées à une copie du référentiel (referentiel_suggestions.g.dart). Le nombre est
// celui que le plan aura, sans jamais l'arrondir vers le haut, tant que le Grist ne change pas (choix de Steph,
// 08/12/2026 : ne jamais annoncer plus de suggestions que le chargement n'en montrera). En démo, le plan ne dépend
// pas des réponses : ce sont les nombres du plan de la démo.

/// Date de la copie du référentiel.
const pocDateDuReferentiel = _dateDuReferentiel;

/// Une suggestion du référentiel, réduite à ce qui décide qui la reçoit.
class PocLigneReferentiel {
  const PocLigneReferentiel(
    this.id,
    this.besoin,
    this.contrainte,
    this.structures,
    this.situations, {
    this.ageMin,
    this.ageMax,
    this.territoires,
  });

  final String id;
  final String? besoin;
  final String? contrainte;
  final int structures;
  final int situations;
  final int? ageMin;
  final int? ageMax;

  /// Départements séparés par des virgules (« 971, 972 »), ou « outre-mer ».
  final String? territoires;
}

/// La structure du jeune, comme la colonne « Authentification » du Grist (« France Travail » vaut aussi pour les
/// conseils départementaux).
enum PocStructure {
  invite(_invite),
  franceTravail(_franceTravail),
  missionLocale(_missionLocale);

  const PocStructure(this._masque);

  final int _masque;

  static PocStructure depuis(AppState state) {
    if (state.isInviteLoginMode()) return PocStructure.invite;
    if (state.isMiloLoginMode()) return PocStructure.missionLocale;
    return PocStructure.franceTravail;
  }
}

/// Ce que le questionnaire sait du jeune au moment du compte.
class PocProfilSuggestions {
  const PocProfilSuggestions({
    required this.structure,
    required this.situation,
    required this.dateNaissance,
    required this.communeRecherche,
    required this.communeHabitation,
    this.modeDemo = false,
  });

  /// Les réponses envoyées à l'API à la fin du questionnaire.
  factory PocProfilSuggestions.depuisLesReponses(OnboardingQuestionnaireAnswers reponses, AppState state) {
    return PocProfilSuggestions(
      structure: PocStructure.depuis(state),
      situation: reponses.situation,
      dateNaissance: reponses.dateNaissance,
      communeRecherche: reponses.villeRecherche,
      communeHabitation: reponses.habitation,
      modeDemo: state.demoState,
    );
  }

  final PocStructure structure;
  final QuestionnaireSituation? situation;
  final DateTime? dateNaissance;
  final QuestionnaireCommune? communeRecherche;
  final QuestionnaireCommune? communeHabitation;
  final bool modeDemo;
}

/// Le nombre de suggestions que le plan aura pour ces objectifs et ces freins.
int estimerNombreDeSuggestions({
  required Set<QuestionnaireObjectif> objectifs,
  required Set<QuestionnaireFrein> freins,
  required PocProfilSuggestions profil,
  required DateTime maintenant,
}) {
  // Comme la demande envoyée à l'API (ActionPlanRequestMapper) : « Rien ne me bloque » remplace les autres freins.
  final freinsEnvoyes = freins.contains(QuestionnaireFrein.rienNeMeBloque)
      ? {QuestionnaireFrein.rienNeMeBloque}
      : freins;
  final themes = [
    for (final objectif in objectifs) objectif.pocTheme,
    for (final frein in freinsEnvoyes) frein.pocTheme,
  ];
  if (profil.modeDemo) {
    return themes.fold(0, (total, theme) => total + (_suggestionsDuPlanDeDemo[theme] ?? 0));
  }
  // Sans situation, l'API ne crée aucun plan.
  final situation = profil.situation;
  if (situation == null) return 0;
  final age = _age(profil.dateNaissance, maintenant);
  final departement = _departement(profil.communeRecherche ?? profil.communeHabitation);
  var total = 0;
  for (final ligne in _referentiel) {
    final eligible =
        (ligne.structures & profil.structure._masque) != 0 &&
        (ligne.situations & situation._masque) != 0 &&
        _ageConvient(ligne, age) &&
        _territoireConvient(ligne, departement);
    if (!eligible) continue;
    // Comme l'API, une suggestion à la fois objectif et frein compterait dans les deux objectifs.
    if (themes.contains(ligne.besoin)) total++;
    if (themes.contains(ligne.contrainte)) total++;
  }
  return total;
}

/// Les objectifs du plan de la démo (assets/mode_demo/plan_action.json) et leur nombre de suggestions.
const _suggestionsDuPlanDeDemo = {
  'DECOUVRIR_METIERS': 8,
  'ENGAGER': 3,
  'PAS_DE_PERMIS': 6,
  'FIN_DE_MOIS': 5,
  'SANTE': 3,
};

/// Comme l'API : l'âge en années révolues ; inconnu, il ne retire aucune suggestion.
int? _age(DateTime? dateNaissance, DateTime maintenant) {
  if (dateNaissance == null) return null;
  final anniversairePasse =
      maintenant.month > dateNaissance.month ||
      (maintenant.month == dateNaissance.month && maintenant.day >= dateNaissance.day);
  return maintenant.year - dateNaissance.year - (anniversairePasse ? 0 : 1);
}

bool _ageConvient(PocLigneReferentiel ligne, int? age) {
  if (age == null) return true;
  final ageMin = ligne.ageMin;
  final ageMax = ligne.ageMax;
  if (ageMin != null && age < ageMin) return false;
  if (ageMax != null && age > ageMax) return false;
  return true;
}

/// Comme l'API : 3 chiffres pour l'outre-mer (971…), 2 sinon (2A et 2B pour la Corse).
String? _departement(QuestionnaireCommune? commune) {
  final code = commune?.code;
  if (code == null || code.length < 2) return null;
  return code.startsWith('97') || code.startsWith('98') ? code.substring(0, 3) : code.substring(0, 2);
}

/// Une suggestion réservée à des départements n'est jamais proposée sans commune.
bool _territoireConvient(PocLigneReferentiel ligne, String? departement) {
  final territoires = ligne.territoires;
  if (territoires == null || territoires.trim().isEmpty) return true;
  if (departement == null) return false;
  return territoires
      .split(',')
      .map((territoire) => territoire.trim().toLowerCase())
      .any(
        (territoire) => territoire.contains('outre-mer')
            ? departement.startsWith('97') || departement.startsWith('98')
            : territoire == departement.toLowerCase(),
      );
}

extension on QuestionnaireSituation {
  int get _masque => switch (this) {
    QuestionnaireSituation.college => _college,
    QuestionnaireSituation.lycee => _lycee,
    QuestionnaireSituation.etudesSuperieures => _etudesSuperieures,
    QuestionnaireSituation.emploi => _emploi,
    QuestionnaireSituation.autre => _autre,
  };
}

/// Le thème de l'objectif dans le plan (codes de l'API, comme ActionPlanRequestMapper).
extension PocThemeObjectif on QuestionnaireObjectif {
  String get pocTheme => switch (this) {
    QuestionnaireObjectif.orienter => 'ORIENTER',
    QuestionnaireObjectif.decouvrirMetiers => 'DECOUVRIR_METIERS',
    QuestionnaireObjectif.former => 'FORMER',
    QuestionnaireObjectif.stageImmersion => 'STAGE_IMMERSION',
    QuestionnaireObjectif.alternance => 'ALTERNANCE',
    QuestionnaireObjectif.emploi => 'EMPLOI',
    QuestionnaireObjectif.engager => 'ENGAGER',
    QuestionnaireObjectif.mobiliteInternationale => 'MOBILITE_INTERNATIONALE',
    QuestionnaireObjectif.accompagne => 'ACCOMPAGNE',
    QuestionnaireObjectif.creerActivite => 'CREER_ACTIVITE',
    QuestionnaireObjectif.vieQuotidienne => 'VIE_QUOTIDIENNE',
  };
}

/// Le thème du frein dans le plan (codes de l'API, comme ActionPlanRequestMapper).
extension PocThemeFrein on QuestionnaireFrein {
  String get pocTheme => switch (this) {
    QuestionnaireFrein.pasDePermis => 'PAS_DE_PERMIS',
    QuestionnaireFrein.pasDeTransport => 'PAS_DE_TRANSPORT',
    QuestionnaireFrein.pasDeLogement => 'PAS_DE_LOGEMENT',
    QuestionnaireFrein.manqueConfiance => 'MANQUE_CONFIANCE',
    QuestionnaireFrein.finDeMois => 'FIN_DE_MOIS',
    QuestionnaireFrein.pasDeDiplome => 'PAS_DE_DIPLOME',
    QuestionnaireFrein.peuExperience => 'PEU_EXPERIENCE',
    QuestionnaireFrein.handicap => 'HANDICAP',
    QuestionnaireFrein.sante => 'SANTE',
    QuestionnaireFrein.gardeEnfant => 'GARDE_ENFANT',
    QuestionnaireFrein.numerique => 'NUMERIQUE',
    QuestionnaireFrein.francais => 'FRANCAIS',
    QuestionnaireFrein.rienNeMeBloque => 'RIEN_NE_ME_BLOQUE',
  };
}
