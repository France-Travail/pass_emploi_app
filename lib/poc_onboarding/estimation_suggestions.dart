import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';

// POC : l'API ne donne aucun nombre de suggestions avant de les créer. Le compteur du questionnaire (« N suggestions
// trouvées pour toi ») additionne donc une estimation par objectif et par frein, seules réponses qui ajoutent des
// suggestions au plan. Les nombres sont PROVISOIRES : ceux des thèmes du plan de la démo (Grist « Référentiel pour
// plan d'action », 05/11/2026) et, pour les autres, une valeur entre 3 et 9. Une vraie version demanderait ce nombre à
// l'API. Les écrans de chargement et « C'est prêt » affichent le vrai nombre dès que le plan est arrivé.
int estimerNombreDeSuggestions({
  required Set<QuestionnaireObjectif> objectifs,
  required Set<QuestionnaireFrein> freins,
}) {
  final parObjectif = objectifs.fold<int>(0, (total, objectif) => total + _parObjectif(objectif));
  final parFrein = freins.fold<int>(0, (total, frein) => total + _parFrein(frein));
  return parObjectif + parFrein;
}

int _parObjectif(QuestionnaireObjectif objectif) => switch (objectif) {
  QuestionnaireObjectif.orienter => 6,
  QuestionnaireObjectif.decouvrirMetiers => 8, // plan de la démo
  QuestionnaireObjectif.former => 5,
  QuestionnaireObjectif.stageImmersion => 5,
  QuestionnaireObjectif.alternance => 6,
  QuestionnaireObjectif.emploi => 9,
  QuestionnaireObjectif.engager => 3, // plan de la démo
  QuestionnaireObjectif.mobiliteInternationale => 4,
  QuestionnaireObjectif.accompagne => 4,
  QuestionnaireObjectif.creerActivite => 5,
  QuestionnaireObjectif.vieQuotidienne => 4,
};

int _parFrein(QuestionnaireFrein frein) => switch (frein) {
  QuestionnaireFrein.pasDePermis => 6, // plan de la démo
  QuestionnaireFrein.pasDeTransport => 4,
  QuestionnaireFrein.pasDeLogement => 5,
  QuestionnaireFrein.manqueConfiance => 3,
  QuestionnaireFrein.finDeMois => 5, // plan de la démo
  QuestionnaireFrein.pasDeDiplome => 4,
  QuestionnaireFrein.peuExperience => 4,
  QuestionnaireFrein.handicap => 3,
  QuestionnaireFrein.sante => 3, // plan de la démo
  QuestionnaireFrein.gardeEnfant => 3,
  QuestionnaireFrein.numerique => 3,
  QuestionnaireFrein.francais => 3,
  QuestionnaireFrein.rienNeMeBloque => 0,
};
