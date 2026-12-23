class AnalyticsScreenNames {
  AnalyticsScreenNames._();

  static const onboardingFirstLaunch = "onboarding/first-launch";
  static const orientationMetiers = "orientation/metiers";
  static const orientationMetierDetail = "orientation/metiers/detail";
  static const orientationResultat = "orientation/resultat";
  static const orientationFavoris = "orientation/favoris";
  static const orientationAucunFavori = "orientation/aucun-favori";
  static const onboardingAccueil = "onboarding/accueil";
  static const onboardingPushNotificationPermission = "onboarding/push-notification-permission";
  static const onboardingNavigation = "onboarding/navigation";
  static const onboardingMonSuivi = "onboarding/mon-suivi";
  static const onboardingChat = "onboarding/chat";
  static const onboardingRecherche = "onboarding/recherche";
  static const onboardingEvenements = "onboarding/evenements";
  static const onboardingoffreEnregistree = "onboarding/offreEnregistree";

  static const login = "login";
  static const repriseCompteInvite = "login/reprise-compte-invite";
  static const forceUpdate = "force_update";

  static String cejInformationPage(int pageNumber) => "entree2/etape-$pageNumber";

  static String orientationQuestions(int stepNumber) => "orientation/questions/etape-$stepNumber";

  static const accueil = "accueil";
  static const monSuivi = "mon_suivi/v2";
  static const chat = "chat";
  static const actualiteMissionLocale = "chat/actualites_mission_locale";
  static const profil = "profil";

  static const contactProfil = "profil/contact";

  static const userActionDetails = "actions/detail";
  static const userActionUpdate = "actions/update";
  static const userActionDuplicate = "actions/duplicate";
  static const updateUserAction = "actions/detail?modifySuccess=true";
  static const createUserActionStep1 = "actions/create/v3/step1";
  static const createUserActionStep2 = "actions/create/v3/step2";
  static const createUserActionStep3 = "actions/create/v3/step3";
  static const createDemarchePersonnalisee = "demarches/creer_demarche_personalisee";
  static const createDemarcheHome = "demarches/creer_demarche";
  static const createDemarcheIaFtStepPrompt = "demarches/creer_demarche/ia-ft/prompt_v3";
  static const createDemarcheIaFtSuggestions = "demarches/creer_demarche/ia-ft/suggestions_v3";
  static const createDemarcheIaFtSuccess = "demarches/creer_demarche/ia-ft/success";
  static const createDemarchePersonnaliseeSuccess = "demarches/creer_demarche/personnalisee/success";
  static const createDemarcheFromReferentielSuccess = "demarches/creer_demarche/referentiel/success";
  static const createDemarcheDuplicateSuccess = "demarches/creer_demarche/duplicate/success";
  static const thematiquesDemarche = "demarches/thematiques";

  static String thematiquesDemarcheDetails(String thematique) => "demarches/thematiques/$thematique";
  static const topDemarches = "demarches/top-demarches";

  static String topDemarcheDetails(String demarche) => "demarches/top-demarches/$demarche";

  static const rendezvousDetails = "rdv/detail";
  static const animationCollectiveDetails = "animation_collective/detail";
  static const sessionMiloDetails = "session_milo/detail";

  static const animationCollectivePartagePageSuccess = "animation_collective/detail?partage-conseiller=true";
  static const sessionMiloPartagePageSuccess = "session_milo/detail?partage-conseiller=true";

  static const rechercheHome = "recherche/home";
  static const rechercheSuggestionsListe = "recherche/suggested_list";

  static String rechercheInitiale(String type) => "recherche/$type/search";

  static String rechercheInitialeResultats(String type) => "recherche/$type/search_results";

  static String rechercheAfficherPlusOffres(String type) => "recherche/$type/search_results?view_more=true";

  static String rechercheModifieeResultats(String type) => "recherche/$type/search_results?update=true";

  static const emploiRecherche = "emploi";
  static const emploiDetails = "recherche/emploi/detail";
  static const emploiFiltres = "recherche/emploi/search_results/filters";
  static const emploiCreateAlert = "/saved_searches/emploi/create";
  static const emploiPartagePage = "/recherche/emploi/detail/partage-conseiller";
  static const emploiPartagePageSuccess = "/recherche/emploi/detail?partage-conseiller=true";

  static const alternanceRecherche = "alternance";
  static const alternanceDetails = "recherche/alternance/detail";
  static const alternanceFiltres = "recherche/alternance/search_results/filters";
  static const alternanceCreateAlert = "/saved_searches/alternance/create";

  static const immersionRecherche = "immersion";
  static const immersionDetails = "recherche/immersion/detail";
  static const immersionContact = "recherche/immersion/detail/contact";
  static const immersionForm = "recherche/immersion/detail/formulaire";

  static String immersionFormSent(bool succeed) => "recherche/immersion/detail/formulaire?success=$succeed";
  static const immersionFiltres = "recherche/immersion/search_results/filters";
  static const immersionCreateAlert = "/saved_searches/immersion/create";

  static const serviceCiviqueRecherche = "service_civique";
  static const serviceCiviqueDetail = "recherche/service_civique/detail";
  static const serviceCiviqueFiltres = "recherche/service_civique/search_results/filters";
  static const serviceCiviqueCreateAlert = "/saved_searches/service_civique/create";

  static const immersionBoulanger = "immersion_boulanger";

  static const eventList = "events/list";

  static const evenementEmploiRecherche = "evenement_emploi";
  static const evenementEmploiDetails = "evenement_emploi/detail";
  static const evenementEmploiFiltres = "evenement_emploi/search_results/filters";
  static const evenementEmploiPartagePageSuccess = "evenement_emploi/detail?partage-conseiller=true";

  static const offreFavorisList = "favoris/list";
  static const offreFavorisListFilterEmploi = "favoris/list?filtre=emploi";
  static const offreFavorisListFilterAlternance = "favoris/list?filtre=alternance";
  static const offreFavorisListFilterImmersion = "favoris/list?filtre=immersion";
  static const offreFavorisListFilterServiceCivique = "favoris/list?filtre=service_civique";

  static const alerteSuggestionsList = "saved_searches/suggested_list";
  static const alerteList = "saved_searches/list";
  static const alerteListFromAccueil = "saved_searches/list/from-accueil";

  static const alerteEmploiDelete = "/saved_searches/emploi/delete";
  static const alerteAlternanceDelete = "/saved_searches/alternance/delete";
  static const alerteImmersionDelete = "/saved_searches/immersion/delete";
  static const alerteServiceCiviqueDelete = "/saved_searches/service-civique/delete";

  static const suppressionAccount = "/profil/suppression-compte";
  static const shareActivity = "/profil/autorisation-partage-conseiller";
  static const notificationPreferences = "/profil/preferences-push-notification";
  static const confidentialite = "/profil/confidentialite";

  static const explicationModeDemo = "/entree/mode-demo";

  static const tutorialPage = "/new-feature_tutorial";

  static const actionCommentsPage = "/actions/detail/comments/view";

  static const cvListPage = "/cv/list";
  static const cguPage = "cgu";

  static const centreNotification = "/centre-notification";

  static String inAppFeedbackFeature(String feature) => "/feedback/$feature/affichage";
  static String inAppFeedbackFeatureFermeture(String feature) => "/feedback/$feature/fermeture";
  static const actionPlanFeedback = "/feedback/action-plan/affichage";
  static const actionPlanDeclaration = "/plan-action/declaration";

  static const etreAccompagne = "etre-accompagne";
  static const etreAccompagneMissionLocale = "etre-accompagne/mission-locale";
  static const etreAccompagneFranceTravail = "etre-accompagne/france-travail";

  static const offreNotFound = "offre_not_found";
}

class AnalyticsActionNames {
  AnalyticsActionNames._();

  static String emploiResultUpdateFavori(bool added) => "/solutions/emploi/search_results?favori=$added";

  static String emploiDetailUpdateFavori(bool added) => "/solutions/emploi/detail?favori=$added";

  static String alternanceResultUpdateFavori(bool added) => "/solutions/alternance/search_results?favori=$added";

  static String alternanceDetailUpdateFavori(bool added) => "/solutions/alternance/detail?favori=$added";

  static String immersionResultUpdateFavori(bool added) => "/solutions/immersion/search_results?favori=$added";

  static String immersionDetailUpdateFavori(bool added) => "/solutions/immersion/detail?favori=$added";

  static String serviceCiviqueResultUpdateFavori(bool added) =>
      "/solutions/service_civique/search_results?favori=$added";

  static String serviceCiviqueDetailUpdateFavori(bool added) => "/solutions/service_civique/detail?favori=$added";

  static String? offreFavoriUpdateFavori(bool added) => added ? null : "favoris/list?favori=$added";

  static const deleteUserAction = "actions/list?deleteSuccess=true";
  static String createAlerteEmploi = "/recherche/emploi/search_results?create_saved_search=true";
  static String createAlerteAlternance = "/recherche/alternance/search_results?create_saved_search=true";
  static String createAlerteImmersion = "/recherche/immersion/search_results?create_saved_search=true";
  static String createAlerteServiceCivique = "/recherche/service-civique/search_results?create_saved_search=true";

  static String deleteAlerteEmploi = "/saved_searches/emploi/list?deleteSuccess=true";
  static String deleteAlerteAlternance = "/saved_searches/alternance/list?deleteSuccess=true";
  static String deleteAlerteImmersion = "/saved_searches/immersion/list?deleteSuccess=true";
  static String deleteAlerteServiceCivique = "/saved_searches/service_civique/list?deleteSuccess=true";

  static const suppressionAccountConfirmation = "/profil/suppression-compte/confirm";
  static const suppressionAccountSucceded = "/login?deleteSuccess=true";

  static const continueTutorial = "/new-feature_tutorial/continue";
  static const skipTutorial = "/new-feature_tutorial/skip";
  static const delayedTutorial = "/new-feature_tutorial/delayed";
  static const doneTutorial = "/new-feature_tutorial/done";

  static const skipRating = "/notation/skip";
  static const negativeRating = "/notation/defavorable";
  static const positiveRating = "/notation/favorable";
  static const proposeIdea = "/notation/proposer-idee";

  static const contactEmailSent = "/contact/email-sent";
}

class AnalyticsEventNames {
  AnalyticsEventNames._();

  static const createActionEventCategory = "Création action/démarche";
  static const createActionOfflineAction = "Action créée hors connexion";

  static const monSuiviCategory = "Mon suivi v2";
  static const monSuiviPeriodName = "Période";

  static const createActionv2EventCategory = "Création action v3";
  static const createActionResultDetailsAction = "Ouvrir le détail d'une action créée";
  static const createActionResultAnotherAction = "Créer une autre action";
  static const createActionResultDismissAction = "Fermer la page de confirmation d'une action créée";
  static const createActionResultMultipleAction = "Créer plusieurs actions";
  static const createActionResultFromOffreSuiviAction = "Créer une action à partir du suivi des offres";

  static const createActionStep1CategoryCategory = "Création action v3 étape 1 - Catégorie";
  static const createActionStep2TitleCategory = "Création action v3 étape 2 - Titre";
  static const createActionStep3StatusCategory = "Création action v3 étape 3 - Statut";
  static const createActionStep3RappelCategory = "Création action v3 étape 3 - Rappel";

  static const createDemarcheEventCategory = "Création démarche";
  static const createDemarcheIaDicterPressed = "Dicter le prompt";
  static const createUserActionDescriptionDicterPressed = "Dicter la description";
  static const createDemarcheIaSuggestionsListCount = "Nombre de suggestions";
  static const createDemarcheIaSuggestionsListDeleted = "Nombre de suggestions supprimées";
  static const createDemarcheFromOffreSuiviAction = "Créer une démarche à partir du suivi des offres";
  static const createDemarcheFromAccueilAction = "Clic - créer une démarche IA - accueil";
  static const createDemarcheThematiquesPressed = "Clic - thématiques";

  static String createActionStep1Action(String category) => "Catégorie : $category";

  static const createActionStep2TitleFromSuggestionAction = "Titre provenant d'une suggestion";
  static const createActionStep2TitleNotFromSuggestionAction = "Titre ne provenant pas d'une suggestion";
  static const createActionStep3EnCoursAction = "Statut : En cours";
  static const createActionStep3TermineAction = "Statut : Terminé";
  static const createActionStep3AvecRappelAction = "Rappel : Oui";
  static const createActionStep3SansRappelAction = "Rappel : Non";

  static const webAuthPageEventCategory = "Mire connexion mobile";
  static const webAuthPageSuccessAction = "Connexion post mire OK";
  static const webAuthPageErrorAction = "Connexion post mire KO";

  static const pushNotificationEventCategory = "Push notifications sur mobile";
  static const pushNotificationOpenedAction = "Ouverture push notification";

  static const pushNotificationAuthorizationStatusEventCategory = "Autorisation des push notifications sur mobile";
  static const pushNotificationAuthorizationStatusAction = "Autorisation";

  static const onboardingPushNotificationPermissionCategory = "Onboarding - Autorisation des push notifications";
  static const onboardingPushNotificationPermissionAcceptAction = "Activer";
  static const onboardingPushNotificationPermissionDeclineAction = "Plus tard";

  static const onboardingCategory = "Onboarding";
  static const onboardingSkipOnboardingAction = "Skip";
  static const onboardingCompletedOnboardingAction = "Terminé";

  static const rendezvousVisioCategory = "Rendez-vous bénéficiaire - visio";
  static const rendezvousVisioDisplayAction = "Affichage";
  static const rendezvousVisioClickAction = "Clic";

  static const actionWithoutDescriptionCategory = "Rattrapage action sans description";

  static const createActionWithoutDescription = "Créer action sans description - popin création de l’action";
  static const createActionWithoutDescriptionAddDescription = "Ajouter description - popin création de l’action";

  static const updateActionWithoutDescription = "Terminer l’action - popin terminer l’action";
  static const updateActionWithoutDescriptionAddDescription = "Ajouter description - popin terminer l’action";

  static const a11yCategory = "Accessibilité app mobile";
  static const a11yWithScreenReader = "Avec lecteur d'écran";
  static const a11yWithoutScreenReader = "Sans lecteur d'écran";
  static const a11yWithTextScale = "Avec agrandissement de texte";
  static const a11yWithoutTextScale = "Sans agrandissement de texte";

  static const aBtestCreationDemarcheSuccessAfficheWith = "Affichage du succès avec nouvelle saisie";
  static const aBtestCreationDemarcheSuccessAfficheWithout = "Affichage du succès sans nouvelle saisie";

  static String feedbackCategory(String feature) => "Feedback pour la fonctionnalité : $feature";
  static const feedback1Action = "Note 1/5";
  static const feedback2Action = "Note 2/5";
  static const feedback3Action = "Note 3/5";
  static const feedback4Action = "Note 4/5";
  static const feedback5Action = "Note 5/5";
  static const actionPlanFeedbackGiveOpinionAction = "Donne ton avis";
  static const actionPlanFeedbackSkipAction = "Passer cette étape";

  static const actionPlanCategory = "Plan d'action";
  static const actionPlanDisplayedAction = "Plan affiché";
  static const actionPlanEmptyAction = "Plan vide";
  static const actionPlanFailureAction = "Échec de récupération";
  static const actionPlanObjectiveExpandedAction = "Objectif déplié";
  static const actionPlanObjectiveCollapsedAction = "Objectif replié";
  static const actionPlanShowMoreAction = "Afficher plus";
  static const actionPlanActionDoneAction = "Démarche cochée";
  static const actionPlanActionUndoneAction = "Démarche décochée";
  static const actionPlanActionDeletedAction = "Démarche supprimée";
  static const actionPlanActionOpenedAction = "Démarche ouverte";
  static const actionPlanObjectiveCompletedAction = "Objectif complété";
  static const actionPlanCompletedAction = "Plan complété";
  static const actionPlanObjectiveUsefulAction = "Avis objectif - Oui";
  static const actionPlanObjectiveNotUsefulAction = "Avis objectif - Pas vraiment";
  static const actionPlanRetryAction = "Réessayer - échec de récupération";
  static const actionPlanEmptyModifierAction = "Modifier - plan vide";
  static const actionPlanModifierAction = "Modifier - bas de page";

  static const questionnaireFirstPassCategory = "Questionnaire - premier passage";
  static const questionnaireUpdateCategory = "Questionnaire - mise à jour";
  static const questionnaireOpenedAction = "Ouverture du questionnaire";
  static const questionnaireExitAction = "Sortie du questionnaire";
  static const questionnaireStepValidatedAction = "Étape validée";
  static const questionnaireStepSkippedAction = "Étape passée";
  static const questionnaireStepBackAction = "Retour en arrière";
  static const questionnaireDepartementAction = "Réponse - Département d'habitation";
  static const questionnaireSituationAction = "Réponse - Situation";
  static const questionnaireSituationAutreAction = "Réponse - Situation autre précisée";
  static const questionnaireObjectifAction = "Réponse - Objectif";
  static const questionnaireObjectifsCountAction = "Réponse - Nombre d'objectifs";
  static const questionnaireDomaineAction = "Réponse - Domaine";
  static const questionnaireZoneAction = "Réponse - Zone de recherche";
  static const questionnaireFreinAction = "Réponse - Frein";
  static const questionnaireFreinsCountAction = "Réponse - Nombre de freins";
  static const questionnaireGeolocationRequestedAction = "Géolocalisation demandée";
  static const questionnaireGeolocationSucceededAction = "Géolocalisation aboutie";
  static const questionnaireGeolocationFailedAction = "Géolocalisation échouée";
  static const questionnaireGenerationOutcomeAction = "Issue de la génération";

  // Les villes ne sont jamais suivies : seulement le type de structure, l'origine de la ville et les volumes.
  static const etreAccompagneCategory = "Être accompagné";
  static const etreAccompagneTuileAction = "Clic sur la tuile de l'accueil";
  static String etreAccompagneRechercheAction(String type) => "Recherche - $type";
  static String etreAccompagneErreurAction(String type) => "Erreur - $type";
  static String etreAccompagneAppelAction(String type) => "Appel - $type";
  static const etreAccompagneAppel3949Action = "Appel - 3949";
  static String etreAccompagneItineraireAction(String type) => "Itinéraire - $type";

  static const accueilCategory = "Accueil";
  static const accueilDetailSemainePressed = "Clic sur le détail de la semaine";
  static const acceuilClicSurSuiviDesOffres = "Clic sur le suivi des offres";

  static const alerteCategory = "Alertes";
  static const alerteCardPressed = "Clic sur une alerte";

  static const themeCategory = "Thème";
  static const themeChangedLight = "Appli lancée en thème clair";
  static const themeChangedDark = "Appli lancée en thème sombre";
  static const themeChangedSystem = "Appli lancée en thème système";

  static const softUpdateCategory = "Mise à jour disponible";
  static const softUpdateDownload = "Télécharger";
  static const softUpdateDismiss = "Plus tard";

  static const orientationCategory = "Orientation";
  static const orientationEntryTileAction = "Clic sur la tuile de l'accueil";
  static const orientationEntryPointAccueil = "Accueil";
  static const orientationEntryPointAccueilPlanAction = "Accueil plan d'action";
  static const orientationVoirLesMetiersAction = "Voir les métiers";
  static const orientationCarteAfficheeAction = "Carte métier affichée";
  static const orientationDetailAction = "Clic sur voir le métier en détail";
  static const orientationJaimeAction = "Clic sur j'aime";
  static const orientationJePasseAction = "Clic sur je passe";
  static const orientationDecisionGeste = "Geste";
  static const orientationDecisionBouton = "Bouton";
  static const orientationDecisionDetail = "Détail";
  static const orientationMetierScopeAction = "Clic sur la fiche MétierScope";
  static const orientationAbandonAction = "Abandon de l'exploration";
}

class AnalyticsCustomDimensions {
  static const userTypeId = '1';
  static const structureId = '2';

  static const appUserType = "jeune";
}
