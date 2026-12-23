import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/configuration/configuration.dart';
import 'package:pass_emploi_app/features/accueil/accueil_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/actualite_mission_locale/actualite_mission_locale_state.dart';
import 'package:pass_emploi_app/features/alerte/create/alerte_create_state.dart';
import 'package:pass_emploi_app/features/alerte/delete/alerte_delete_state.dart';
import 'package:pass_emploi_app/features/alerte/list/alerte_list_state.dart';
import 'package:pass_emploi_app/features/auto_desinscription/auto_desinscription_state.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_state.dart';
import 'package:pass_emploi_app/features/campagne/campagne_state.dart';
import 'package:pass_emploi_app/features/cgu/cgu_state.dart';
import 'package:pass_emploi_app/features/chat/brouillon/chat_brouillon_state.dart';
import 'package:pass_emploi_app/features/chat/messages/chat_state.dart';
import 'package:pass_emploi_app/features/chat/partage/chat_partage_state.dart';
import 'package:pass_emploi_app/features/chat/piece_jointe/piece_jointe_state.dart';
import 'package:pass_emploi_app/features/chat/preview_file/preview_file_state.dart';
import 'package:pass_emploi_app/features/chat/status/chat_status_state.dart';
import 'package:pass_emploi_app/features/communications/communications_state.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/comptage_des_heures_state.dart';
import 'package:pass_emploi_app/features/configuration/configuration_state.dart';
import 'package:pass_emploi_app/features/connectivity/connectivity_state.dart';
import 'package:pass_emploi_app/features/contact_immersion/contact_immersion_state.dart';
import 'package:pass_emploi_app/features/criteres_recherche_persist/criteres_recherche_persist_state.dart';
import 'package:pass_emploi_app/features/cv/cv_state.dart';
import 'package:pass_emploi_app/features/date_consultation_actualite_mission_locale/date_consultation_actualite_mission_locale_state.dart';
import 'package:pass_emploi_app/features/date_consultation_notification/date_consultation_notification_state.dart';
import 'package:pass_emploi_app/features/date_consultation_offre/date_consultation_offre_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_state.dart';
import 'package:pass_emploi_app/features/demarche/create/create_demarche_state.dart';
import 'package:pass_emploi_app/features/demarche/create_demarche_batch/create_demarche_batch_state.dart';
import 'package:pass_emploi_app/features/demarche/search/seach_demarche_state.dart';
import 'package:pass_emploi_app/features/demarche/update/update_demarche_state.dart';
import 'package:pass_emploi_app/features/details_jeune/details_jeune_state.dart';
import 'package:pass_emploi_app/features/developer_option/activation/developer_options_state.dart';
import 'package:pass_emploi_app/features/developer_option/matomo/matomo_logging_state.dart';
import 'package:pass_emploi_app/features/evenement_emploi/details/evenement_emploi_details_state.dart';
import 'package:pass_emploi_app/features/events/list/event_list_state.dart';
import 'package:pass_emploi_app/features/favori/ids/favori_ids_state.dart';
import 'package:pass_emploi_app/features/favori/list/favori_list_state.dart';
import 'package:pass_emploi_app/features/favori/update/favori_update_state.dart';
import 'package:pass_emploi_app/features/feature_flip/feature_flip_state.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_state.dart';
import 'package:pass_emploi_app/features/fonctionnalites/fonctionnalites_state.dart';
import 'package:pass_emploi_app/features/ft_ia_tutorial/ft_ia_tutorial_state.dart';
import 'package:pass_emploi_app/features/ia_ft_suggestions/ia_ft_suggestions_state.dart';
import 'package:pass_emploi_app/features/immersion/details/immersion_details_state.dart';
import 'package:pass_emploi_app/features/in_app_feedback/in_app_feedback_state.dart';
import 'package:pass_emploi_app/features/in_app_notifications/in_app_notifications_state.dart';
import 'package:pass_emploi_app/features/invite_prenom/invite_prenom_state.dart';
import 'package:pass_emploi_app/features/location/search_location_state.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/matching_demarche/matching_demarche_state.dart';
import 'package:pass_emploi_app/features/message_important/message_important_state.dart';
import 'package:pass_emploi_app/features/metier/search_metier_state.dart';
import 'package:pass_emploi_app/features/mon_suivi/mon_suivi_state.dart';
import 'package:pass_emploi_app/features/offre_emploi/details/offre_emploi_details_state.dart';
import 'package:pass_emploi_app/features/offres_suivies/offres_suivies_state.dart';
import 'package:pass_emploi_app/features/onboarding/onboarding_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/features/preferences/preferences_state.dart';
import 'package:pass_emploi_app/features/preferences/update/preferences_update_state.dart';
import 'package:pass_emploi_app/features/preferred_login_mode/preferred_login_mode_state.dart';
import 'package:pass_emploi_app/features/rating/rating_state.dart';
import 'package:pass_emploi_app/features/recherche/recherche_state.dart';
import 'package:pass_emploi_app/features/recherches_recentes/recherches_recentes_state.dart';
import 'package:pass_emploi_app/features/remote_campagne_accueil/remote_campagne_accueil_state.dart';
import 'package:pass_emploi_app/features/rendezvous/details/rendezvous_details_state.dart';
import 'package:pass_emploi_app/features/service_civique/detail/service_civique_detail_state.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_state.dart';
import 'package:pass_emploi_app/features/soft_update/soft_update_state.dart';
import 'package:pass_emploi_app/features/suggestions_recherche/list/suggestions_recherche_state.dart';
import 'package:pass_emploi_app/features/suggestions_recherche/traiter/traiter_suggestion_recherche_state.dart';
import 'package:pass_emploi_app/features/suppression_compte/suppression_compte_state.dart';
import 'package:pass_emploi_app/features/thematiques_demarche/thematiques_demarche_state.dart';
import 'package:pass_emploi_app/features/theme/theme_state.dart';
import 'package:pass_emploi_app/features/top_demarche/top_demarche_state.dart';
import 'package:pass_emploi_app/features/tutorial/tutorial_state.dart';
import 'package:pass_emploi_app/features/user_action/create/pending/user_action_create_pending_state.dart';
import 'package:pass_emploi_app/features/user_action/create/user_action_create_state.dart';
import 'package:pass_emploi_app/features/user_action/delete/user_action_delete_state.dart';
import 'package:pass_emploi_app/features/user_action/details/user_action_details_state.dart';
import 'package:pass_emploi_app/features/user_action/update/user_action_update_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/alerte/immersion_alerte.dart';
import 'package:pass_emploi_app/models/alerte/offre_emploi_alerte.dart';
import 'package:pass_emploi_app/models/alerte/service_civique_alerte.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/feature_flip.dart';
import 'package:pass_emploi_app/models/fonctionnalite.dart';
import 'package:pass_emploi_app/models/immersion.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/offre_emploi.dart';
import 'package:pass_emploi_app/models/onboarding.dart';
import 'package:pass_emploi_app/models/service_civique.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_state.dart';
import 'package:pass_emploi_app/features/structures_accompagnement/structures_accompagnement_state.dart';
import 'package:pass_emploi_app/features/too_many_requests/too_many_requests_state.dart';
import 'package:pass_emploi_app/features/orientation/questions/orientation_questions_state.dart';

import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';

import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_state.dart';

/*AUTOGENERATE-REDUX-APP-STATE-IMPORT*/

class AppState extends Equatable {
  final ConfigurationState configurationState;
  final FeatureFlipState featureFlipState;
  final LoginState loginState;
  final DeepLinkState deepLinkState;
  final UserActionDetailsState userActionDetailsState;
  final UserActionCreateState userActionCreateState;
  final UserActionCreatePendingState userActionCreatePendingState;
  final UserActionUpdateState userActionUpdateState;
  final UserActionDeleteState userActionDeleteState;
  final CreateDemarcheState createDemarcheState;
  final SearchDemarcheState searchDemarcheState;
  final UpdateDemarcheState updateDemarcheState;
  final DetailsJeuneState detailsJeuneState;
  final ChatStatusState chatStatusState;
  final ChatState chatState;
  final OffreEmploiDetailsState offreEmploiDetailsState;
  final FavoriListState favoriListState;
  final FavoriIdsState<OffreEmploi> offreEmploiFavorisIdsState;
  final FavoriIdsState<Immersion> immersionFavorisIdsState;
  final FavoriIdsState<ServiceCivique> serviceCiviqueFavorisIdsState;
  final FavoriUpdateState favoriUpdateState;
  final SearchLocationState searchLocationState;
  final SearchMetierState searchMetierState;
  final RendezvousDetailsState rendezvousDetailsState;
  final ImmersionDetailsState immersionDetailsState;
  final AlerteCreateState<OffreEmploiAlerte> offreEmploiAlerteCreateState;
  final AlerteCreateState<ImmersionAlerte> immersionAlerteCreateState;
  final AlerteCreateState<ServiceCiviqueAlerte> serviceCiviqueAlerteCreateState;
  final AlerteListState alerteListState;
  final AlerteDeleteState alerteDeleteState;
  final ServiceCiviqueDetailState serviceCiviqueDetailState;
  final bool demoState;
  final SuppressionCompteState suppressionCompteState;
  final CampagneState campagneState;
  final PiecesJointesState piecesJointesState;
  final DeveloperOptionsState developerOptionsState;
  final MatomoLoggingState matomoLoggingState;
  final PreviewFileState previewFileState;
  final ChatBrouillonState chatBrouillonState;
  final ChatPartageState chatPartageState;
  final TutorialState tutorialState;
  final PreferencesState preferencesState;
  final PreferencesUpdateState preferencesUpdateState;
  final RatingState ratingState;
  final SuggestionsRechercheState suggestionsRechercheState;
  final TraiterSuggestionRechercheState traiterSuggestionRechercheState;
  final EventListState eventListState;
  final RechercheEmploiState rechercheEmploiState;
  final RechercheImmersionState rechercheImmersionState;
  final RechercheServiceCiviqueState rechercheServiceCiviqueState;
  final RechercheEvenementEmploiState rechercheEvenementEmploiState;
  final RecherchesRecentesState recherchesRecentesState;
  final ContactImmersionState contactImmersionState;
  final AccueilState accueilState;
  final CvState cvState;
  final EvenementEmploiDetailsState evenementEmploiDetailsState;
  final ThematiqueDemarcheState thematiquesDemarcheState;
  final TopDemarcheState topDemarcheState;
  final SessionMiloDetailsState sessionMiloDetailsState;
  final ConnectivityState connectivityState;
  final MonSuiviState monSuiviState;
  final PreferredLoginModeState preferredLoginModeState;
  final InvitePrenomState invitePrenomState;
  final OnboardingState onboardingState;
  final FirstLaunchOnboardingState firstLaunchOnboardingState;
  final MessageImportantState messageImportantState;
  final MatchingDemarcheState matchingDemarcheState;
  final CguState cguState;
  final DateConsultationOffreState dateConsultationOffreState;
  final InAppFeedbackState inAppFeedbackState;
  final InAppNotificationsState inAppNotificationsState;
  final DateConsultationNotificationState dateConsultationNotificationState;
  final DateConsultationActualiteMissionLocaleState dateConsultationActualiteMissionLocaleState;
  final RemoteCampagneAccueilState remoteCampagneAccueilState;
  final AutoInscriptionState autoInscriptionState;
  final OffresSuiviesState offresSuiviesState;
  final ComptageDesHeuresState comptageDesHeuresState;
  final IaFtSuggestionsState iaFtSuggestionsState;
  final CreateDemarcheBatchState createDemarcheBatchState;
  final FtIaTutorialState ftIaTutorialState;
  final ActualiteMissionLocaleState actualiteMissionLocaleState;
  final AutoDesinscriptionState autoDesinscriptionState;
  final ThemeState themeState;
  final SoftUpdateState softUpdateState;
  final CriteresRecherchePersistState criteresRecherchePersistState;
  final CommunicationsState communicationsState;
  final OnboardingQuestionnaireState onboardingQuestionnaireState;
  final ActionPlanState actionPlanState;
  final ActionPlanDeclarationState actionPlanDeclarationState;
  final FonctionnalitesState fonctionnalitesState;
  final RepriseCompteInviteState repriseCompteInviteState;
  final StructuresAccompagnementState structuresAccompagnementState;
  final TooManyRequestsState tooManyRequestsState;
  final OrientationQuestionsState orientationQuestionsState;
  final OrientationExplorationState orientationExplorationState;
  final OrientationFavorisState orientationFavorisState;
  /*AUTOGENERATE-REDUX-APP-STATE-PROPERTY*/

  AppState({
    required this.configurationState,
    required this.featureFlipState,
    required this.loginState,
    required this.deepLinkState,
    required this.userActionDetailsState,
    required this.userActionCreateState,
    required this.userActionCreatePendingState,
    required this.userActionUpdateState,
    required this.userActionDeleteState,
    required this.createDemarcheState,
    required this.searchDemarcheState,
    required this.updateDemarcheState,
    required this.detailsJeuneState,
    required this.chatStatusState,
    required this.chatState,
    required this.offreEmploiDetailsState,
    required this.favoriListState,
    required this.offreEmploiFavorisIdsState,
    required this.immersionFavorisIdsState,
    required this.serviceCiviqueFavorisIdsState,
    required this.favoriUpdateState,
    required this.searchLocationState,
    required this.searchMetierState,
    required this.rendezvousDetailsState,
    required this.immersionDetailsState,
    required this.offreEmploiAlerteCreateState,
    required this.immersionAlerteCreateState,
    required this.serviceCiviqueAlerteCreateState,
    required this.alerteListState,
    required this.alerteDeleteState,
    required this.serviceCiviqueDetailState,
    required this.suppressionCompteState,
    required this.demoState,
    required this.campagneState,
    required this.piecesJointesState,
    required this.developerOptionsState,
    required this.matomoLoggingState,
    required this.previewFileState,
    required this.chatBrouillonState,
    required this.chatPartageState,
    required this.tutorialState,
    required this.preferencesState,
    required this.preferencesUpdateState,
    required this.ratingState,
    required this.suggestionsRechercheState,
    required this.traiterSuggestionRechercheState,
    required this.eventListState,
    required this.rechercheEmploiState,
    required this.rechercheImmersionState,
    required this.rechercheServiceCiviqueState,
    required this.rechercheEvenementEmploiState,
    required this.recherchesRecentesState,
    required this.contactImmersionState,
    required this.accueilState,
    required this.cvState,
    required this.evenementEmploiDetailsState,
    required this.thematiquesDemarcheState,
    required this.topDemarcheState,
    required this.sessionMiloDetailsState,
    required this.connectivityState,
    required this.monSuiviState,
    required this.preferredLoginModeState,
    required this.invitePrenomState,
    required this.onboardingState,
    required this.firstLaunchOnboardingState,
    required this.messageImportantState,
    required this.matchingDemarcheState,
    required this.cguState,
    required this.dateConsultationOffreState,
    required this.inAppFeedbackState,
    required this.inAppNotificationsState,
    required this.dateConsultationNotificationState,
    required this.dateConsultationActualiteMissionLocaleState,
    required this.remoteCampagneAccueilState,
    required this.autoInscriptionState,
    required this.offresSuiviesState,
    required this.comptageDesHeuresState,
    required this.iaFtSuggestionsState,
    required this.createDemarcheBatchState,
    required this.ftIaTutorialState,
    required this.actualiteMissionLocaleState,
    required this.autoDesinscriptionState,
    required this.themeState,
    required this.softUpdateState,
    required this.criteresRecherchePersistState,
    required this.communicationsState,
    required this.onboardingQuestionnaireState,
    required this.actionPlanState,
    required this.actionPlanDeclarationState,
    required this.fonctionnalitesState,
    required this.repriseCompteInviteState,
    required this.structuresAccompagnementState,
    required this.tooManyRequestsState,
    required this.orientationQuestionsState,
    required this.orientationExplorationState,
    required this.orientationFavorisState,
    /*AUTOGENERATE-REDUX-APP-STATE-CONSTRUCTOR*/
  });

  AppState copyWith({
    FeatureFlipState? featureFlipState,
    LoginState? loginState,
    UserActionDetailsState? userActionDetailsState,
    UserActionCreateState? userActionCreateState,
    UserActionCreatePendingState? userActionCreatePendingState,
    UserActionUpdateState? userActionUpdateState,
    UserActionDeleteState? userActionDeleteState,
    CreateDemarcheState? createDemarcheState,
    SearchDemarcheState? searchDemarcheState,
    UpdateDemarcheState? updateDemarcheState,
    DetailsJeuneState? detailsJeuneState,
    ChatStatusState? chatStatusState,
    ChatState? chatState,
    DeepLinkState? deepLinkState,
    FavoriListState? favoriListState,
    FavoriIdsState<OffreEmploi>? offreEmploiFavorisIdsState,
    FavoriIdsState<Immersion>? immersionFavorisIdsState,
    FavoriIdsState<ServiceCivique>? serviceCiviqueFavorisIdsState,
    FavoriUpdateState? favoriUpdateState,
    SearchLocationState? searchLocationState,
    SearchMetierState? searchMetierState,
    RendezvousDetailsState? rendezvousDetailsState,
    OffreEmploiDetailsState? offreEmploiDetailsState,
    ImmersionDetailsState? immersionDetailsState,
    AlerteCreateState<OffreEmploiAlerte>? offreEmploiAlerteCreateState,
    AlerteCreateState<ImmersionAlerte>? immersionAlerteCreateState,
    AlerteCreateState<ServiceCiviqueAlerte>? serviceCiviqueAlerteCreateState,
    ConfigurationState? configurationState,
    AlerteListState? alerteListState,
    AlerteDeleteState? alerteDeleteState,
    ServiceCiviqueDetailState? serviceCiviqueDetailState,
    SuppressionCompteState? suppressionCompteState,
    bool? demoState,
    CampagneState? campagneState,
    PiecesJointesState? piecesJointesState,
    DeveloperOptionsState? developerOptionsState,
    MatomoLoggingState? matomoLoggingState,
    PreviewFileState? previewFileState,
    ChatBrouillonState? chatBrouillonState,
    ChatPartageState? chatPartageState,
    TutorialState? tutorialState,
    PreferencesState? preferencesState,
    PreferencesUpdateState? preferencesUpdateState,
    RatingState? ratingState,
    SuggestionsRechercheState? suggestionsRechercheState,
    TraiterSuggestionRechercheState? traiterSuggestionRechercheState,
    EventListState? eventListState,
    RechercheEmploiState? rechercheEmploiState,
    RechercheImmersionState? rechercheImmersionState,
    RechercheServiceCiviqueState? rechercheServiceCiviqueState,
    RechercheEvenementEmploiState? rechercheEvenementEmploiState,
    RecherchesRecentesState? recherchesRecentesState,
    ContactImmersionState? contactImmersionState,
    AccueilState? accueilState,
    CvState? cvState,
    EvenementEmploiDetailsState? evenementEmploiDetailsState,
    ThematiqueDemarcheState? thematiquesDemarcheState,
    TopDemarcheState? topDemarcheState,
    SessionMiloDetailsState? sessionMiloDetailsState,
    ConnectivityState? connectivityState,
    MonSuiviState? monSuiviState,
    PreferredLoginModeState? preferredLoginModeState,
    InvitePrenomState? invitePrenomState,
    OnboardingState? onboardingState,
    FirstLaunchOnboardingState? firstLaunchOnboardingState,
    MessageImportantState? messageImportantState,
    MatchingDemarcheState? matchingDemarcheState,
    CguState? cguState,
    DateConsultationOffreState? dateConsultationOffreState,
    InAppFeedbackState? inAppFeedbackState,
    InAppNotificationsState? inAppNotificationsState,
    DateConsultationNotificationState? dateConsultationNotificationState,
    DateConsultationActualiteMissionLocaleState? dateConsultationActualiteMissionLocaleState,
    RemoteCampagneAccueilState? remoteCampagneAccueilState,
    AutoInscriptionState? autoInscriptionState,
    OffresSuiviesState? offresSuiviesState,
    ComptageDesHeuresState? comptageDesHeuresState,
    IaFtSuggestionsState? iaFtSuggestionsState,
    CreateDemarcheBatchState? createDemarcheBatchState,
    FtIaTutorialState? ftIaTutorialState,
    ActualiteMissionLocaleState? actualiteMissionLocaleState,
    AutoDesinscriptionState? autoDesinscriptionState,
    ThemeState? themeState,
    SoftUpdateState? softUpdateState,
    CriteresRecherchePersistState? criteresRecherchePersistState,
    CommunicationsState? communicationsState,
    OnboardingQuestionnaireState? onboardingQuestionnaireState,
    ActionPlanState? actionPlanState,
    ActionPlanDeclarationState? actionPlanDeclarationState,
    FonctionnalitesState? fonctionnalitesState,
    RepriseCompteInviteState? repriseCompteInviteState,
    StructuresAccompagnementState? structuresAccompagnementState,
    TooManyRequestsState? tooManyRequestsState,
    OrientationQuestionsState? orientationQuestionsState,
    OrientationExplorationState? orientationExplorationState,
    OrientationFavorisState? orientationFavorisState,
    /*AUTOGENERATE-REDUX-APP-STATE-COPYPARAM*/
  }) {
    return AppState(
      featureFlipState: featureFlipState ?? this.featureFlipState,
      loginState: loginState ?? this.loginState,
      deepLinkState: deepLinkState ?? this.deepLinkState,
      userActionDetailsState: userActionDetailsState ?? this.userActionDetailsState,
      userActionCreateState: userActionCreateState ?? this.userActionCreateState,
      userActionCreatePendingState: userActionCreatePendingState ?? this.userActionCreatePendingState,
      userActionUpdateState: userActionUpdateState ?? this.userActionUpdateState,
      userActionDeleteState: userActionDeleteState ?? this.userActionDeleteState,
      createDemarcheState: createDemarcheState ?? this.createDemarcheState,
      searchDemarcheState: searchDemarcheState ?? this.searchDemarcheState,
      updateDemarcheState: updateDemarcheState ?? this.updateDemarcheState,
      detailsJeuneState: detailsJeuneState ?? this.detailsJeuneState,
      chatStatusState: chatStatusState ?? this.chatStatusState,
      chatState: chatState ?? this.chatState,
      offreEmploiDetailsState: offreEmploiDetailsState ?? this.offreEmploiDetailsState,
      favoriListState: favoriListState ?? this.favoriListState,
      offreEmploiFavorisIdsState: offreEmploiFavorisIdsState ?? this.offreEmploiFavorisIdsState,
      immersionFavorisIdsState: immersionFavorisIdsState ?? this.immersionFavorisIdsState,
      serviceCiviqueFavorisIdsState: serviceCiviqueFavorisIdsState ?? this.serviceCiviqueFavorisIdsState,
      favoriUpdateState: favoriUpdateState ?? this.favoriUpdateState,
      searchLocationState: searchLocationState ?? this.searchLocationState,
      searchMetierState: searchMetierState ?? this.searchMetierState,
      rendezvousDetailsState: rendezvousDetailsState ?? this.rendezvousDetailsState,
      immersionDetailsState: immersionDetailsState ?? this.immersionDetailsState,
      offreEmploiAlerteCreateState: offreEmploiAlerteCreateState ?? this.offreEmploiAlerteCreateState,
      immersionAlerteCreateState: immersionAlerteCreateState ?? this.immersionAlerteCreateState,
      serviceCiviqueAlerteCreateState: serviceCiviqueAlerteCreateState ?? this.serviceCiviqueAlerteCreateState,
      configurationState: configurationState ?? this.configurationState,
      alerteListState: alerteListState ?? this.alerteListState,
      alerteDeleteState: alerteDeleteState ?? this.alerteDeleteState,
      serviceCiviqueDetailState: serviceCiviqueDetailState ?? this.serviceCiviqueDetailState,
      suppressionCompteState: suppressionCompteState ?? this.suppressionCompteState,
      demoState: demoState ?? this.demoState,
      campagneState: campagneState ?? this.campagneState,
      piecesJointesState: piecesJointesState ?? this.piecesJointesState,
      developerOptionsState: developerOptionsState ?? this.developerOptionsState,
      matomoLoggingState: matomoLoggingState ?? this.matomoLoggingState,
      previewFileState: previewFileState ?? this.previewFileState,
      chatBrouillonState: chatBrouillonState ?? this.chatBrouillonState,
      chatPartageState: chatPartageState ?? this.chatPartageState,
      tutorialState: tutorialState ?? this.tutorialState,
      preferencesState: preferencesState ?? this.preferencesState,
      preferencesUpdateState: preferencesUpdateState ?? this.preferencesUpdateState,
      ratingState: ratingState ?? this.ratingState,
      suggestionsRechercheState: suggestionsRechercheState ?? this.suggestionsRechercheState,
      traiterSuggestionRechercheState: traiterSuggestionRechercheState ?? this.traiterSuggestionRechercheState,
      eventListState: eventListState ?? this.eventListState,
      rechercheEmploiState: rechercheEmploiState ?? this.rechercheEmploiState,
      rechercheImmersionState: rechercheImmersionState ?? this.rechercheImmersionState,
      rechercheServiceCiviqueState: rechercheServiceCiviqueState ?? this.rechercheServiceCiviqueState,
      rechercheEvenementEmploiState: rechercheEvenementEmploiState ?? this.rechercheEvenementEmploiState,
      recherchesRecentesState: recherchesRecentesState ?? this.recherchesRecentesState,
      contactImmersionState: contactImmersionState ?? this.contactImmersionState,
      accueilState: accueilState ?? this.accueilState,
      cvState: cvState ?? this.cvState,
      evenementEmploiDetailsState: evenementEmploiDetailsState ?? this.evenementEmploiDetailsState,
      thematiquesDemarcheState: thematiquesDemarcheState ?? this.thematiquesDemarcheState,
      topDemarcheState: topDemarcheState ?? this.topDemarcheState,
      sessionMiloDetailsState: sessionMiloDetailsState ?? this.sessionMiloDetailsState,
      connectivityState: connectivityState ?? this.connectivityState,
      monSuiviState: monSuiviState ?? this.monSuiviState,
      preferredLoginModeState: preferredLoginModeState ?? this.preferredLoginModeState,
      invitePrenomState: invitePrenomState ?? this.invitePrenomState,
      onboardingState: onboardingState ?? this.onboardingState,
      firstLaunchOnboardingState: firstLaunchOnboardingState ?? this.firstLaunchOnboardingState,
      messageImportantState: messageImportantState ?? this.messageImportantState,
      matchingDemarcheState: matchingDemarcheState ?? this.matchingDemarcheState,
      cguState: cguState ?? this.cguState,
      dateConsultationOffreState: dateConsultationOffreState ?? this.dateConsultationOffreState,
      inAppFeedbackState: inAppFeedbackState ?? this.inAppFeedbackState,
      inAppNotificationsState: inAppNotificationsState ?? this.inAppNotificationsState,
      dateConsultationNotificationState: dateConsultationNotificationState ?? this.dateConsultationNotificationState,
      dateConsultationActualiteMissionLocaleState:
          dateConsultationActualiteMissionLocaleState ?? this.dateConsultationActualiteMissionLocaleState,
      remoteCampagneAccueilState: remoteCampagneAccueilState ?? this.remoteCampagneAccueilState,
      autoInscriptionState: autoInscriptionState ?? this.autoInscriptionState,
      offresSuiviesState: offresSuiviesState ?? this.offresSuiviesState,
      comptageDesHeuresState: comptageDesHeuresState ?? this.comptageDesHeuresState,
      iaFtSuggestionsState: iaFtSuggestionsState ?? this.iaFtSuggestionsState,
      createDemarcheBatchState: createDemarcheBatchState ?? this.createDemarcheBatchState,
      ftIaTutorialState: ftIaTutorialState ?? this.ftIaTutorialState,
      actualiteMissionLocaleState: actualiteMissionLocaleState ?? this.actualiteMissionLocaleState,
      autoDesinscriptionState: autoDesinscriptionState ?? this.autoDesinscriptionState,
      themeState: themeState ?? this.themeState,
      softUpdateState: softUpdateState ?? this.softUpdateState,
      criteresRecherchePersistState: criteresRecherchePersistState ?? this.criteresRecherchePersistState,
      communicationsState: communicationsState ?? this.communicationsState,
      onboardingQuestionnaireState: onboardingQuestionnaireState ?? this.onboardingQuestionnaireState,
      actionPlanState: actionPlanState ?? this.actionPlanState,
      actionPlanDeclarationState: actionPlanDeclarationState ?? this.actionPlanDeclarationState,
      fonctionnalitesState: fonctionnalitesState ?? this.fonctionnalitesState,
      repriseCompteInviteState: repriseCompteInviteState ?? this.repriseCompteInviteState,
      structuresAccompagnementState: structuresAccompagnementState ?? this.structuresAccompagnementState,
      tooManyRequestsState: tooManyRequestsState ?? this.tooManyRequestsState,
      orientationQuestionsState: orientationQuestionsState ?? this.orientationQuestionsState,
      orientationExplorationState: orientationExplorationState ?? this.orientationExplorationState,
      orientationFavorisState: orientationFavorisState ?? this.orientationFavorisState,
      /*AUTOGENERATE-REDUX-APP-STATE-COPYBODY*/
    );
  }

  factory AppState.initialState({Configuration? configuration}) {
    return AppState(
      featureFlipState: FeatureFlipState(FeatureFlip.initial()),
      loginState: LoginNotInitializedState(),
      deepLinkState: DeepLinkState.notInitialized(),
      userActionDetailsState: UserActionDetailsNotInitializedState(),
      userActionCreateState: UserActionCreateNotInitializedState(),
      userActionCreatePendingState: UserActionCreatePendingNotInitializedState(),
      userActionUpdateState: UserActionUpdateNotInitializedState(),
      userActionDeleteState: UserActionDeleteNotInitializedState(),
      detailsJeuneState: DetailsJeuneNotInitializedState(),
      createDemarcheState: CreateDemarcheNotInitializedState(),
      searchDemarcheState: SearchDemarcheNotInitializedState(),
      updateDemarcheState: UpdateDemarcheNotInitializedState(),
      chatStatusState: ChatStatusNotInitializedState(),
      chatState: ChatNotInitializedState(),
      offreEmploiDetailsState: OffreEmploiDetailsNotInitializedState(),
      favoriListState: FavoriListNotInitializedState(),
      offreEmploiFavorisIdsState: FavoriIdsState<OffreEmploi>.notInitialized(),
      immersionFavorisIdsState: FavoriIdsState<Immersion>.notInitialized(),
      serviceCiviqueFavorisIdsState: FavoriIdsState<ServiceCivique>.notInitialized(),
      favoriUpdateState: FavoriUpdateState({}),
      searchLocationState: SearchLocationState([]),
      searchMetierState: SearchMetierState([]),
      rendezvousDetailsState: RendezvousDetailsNotInitializedState(),
      immersionDetailsState: ImmersionDetailsNotInitializedState(),
      offreEmploiAlerteCreateState: AlerteCreateState<OffreEmploiAlerte>.notInitialized(),
      immersionAlerteCreateState: AlerteCreateState<ImmersionAlerte>.notInitialized(),
      serviceCiviqueAlerteCreateState: AlerteCreateState<ServiceCiviqueAlerte>.notInitialized(),
      configurationState: ConfigurationState(configuration),
      alerteListState: AlerteListNotInitializedState(),
      alerteDeleteState: AlerteDeleteNotInitializedState(),
      serviceCiviqueDetailState: ServiceCiviqueDetailNotInitializedState(),
      demoState: false,
      suppressionCompteState: SuppressionCompteNotInitializedState(),
      campagneState: CampagneState(null, []),
      piecesJointesState: PiecesJointesState({}, {}),
      developerOptionsState: DeveloperOptionsNotInitializedState(),
      matomoLoggingState: MatomoLoggingState([]),
      previewFileState: PreviewFileNotInitializedState(),
      chatBrouillonState: ChatBrouillonState(null),
      chatPartageState: ChatPartageNotInitializedState(),
      tutorialState: TutorialNotInitializedState(),
      preferencesState: PreferencesNotInitializedState(),
      preferencesUpdateState: PreferencesUpdateNotInitializedState(),
      ratingState: RatingNotInitializedState(),
      suggestionsRechercheState: SuggestionsRechercheNotInitializedState(),
      traiterSuggestionRechercheState: TraiterSuggestionRechercheNotInitializedState(),
      eventListState: EventListNotInitializedState(),
      rechercheEmploiState: RechercheState.initial(),
      rechercheImmersionState: RechercheState.initial(),
      rechercheServiceCiviqueState: RechercheState.initial(),
      rechercheEvenementEmploiState: RechercheState.initial(),
      recherchesRecentesState: RecherchesRecentesState([]),
      contactImmersionState: ContactImmersionNotInitializedState(),
      accueilState: AccueilNotInitializedState(),
      cvState: CvNotInitializedState(),
      evenementEmploiDetailsState: EvenementEmploiDetailsNotInitializedState(),
      thematiquesDemarcheState: ThematiqueDemarcheNotInitializedState(),
      topDemarcheState: TopDemarcheNotInitializedState(),
      sessionMiloDetailsState: SessionMiloDetailsNotInitializedState(),
      connectivityState: ConnectivityState.notInitialized(),
      monSuiviState: MonSuiviNotInitializedState(),
      preferredLoginModeState: PreferredLoginModeNotInitializedState(),
      invitePrenomState: InvitePrenomNotInitializedState(),
      onboardingState: OnboardingState(),
      firstLaunchOnboardingState: FirstLaunchOnboardingNotInitializedState(),
      messageImportantState: MessageImportantNotInitializedState(),
      matchingDemarcheState: MatchingDemarcheNotInitializedState(),
      cguState: CguNotInitializedState(),
      dateConsultationOffreState: DateConsultationOffreState(),
      inAppFeedbackState: InAppFeedbackState(),
      inAppNotificationsState: InAppNotificationsNotInitializedState(),
      dateConsultationNotificationState: DateConsultationNotificationState(),
      dateConsultationActualiteMissionLocaleState: DateConsultationActualiteMissionLocaleState(),
      remoteCampagneAccueilState: RemoteCampagneAccueilState(),
      autoInscriptionState: AutoInscriptionNotInitializedState(),
      offresSuiviesState: OffresSuiviesState(),
      comptageDesHeuresState: ComptageDesHeuresNotInitializedState(),
      iaFtSuggestionsState: IaFtSuggestionsNotInitializedState(),
      createDemarcheBatchState: CreateDemarcheBatchNotInitializedState(),
      ftIaTutorialState: FtIaTutorialState(false),
      actualiteMissionLocaleState: ActualiteMissionLocaleNotInitializedState(),
      autoDesinscriptionState: AutoDesinscriptionNotInitializedState(),
      themeState: ThemeNotInitializedState(),
      softUpdateState: SoftUpdateNotShownState(),
      criteresRecherchePersistState: CriteresRecherchePersistNotInitializedState(),
      communicationsState: CommunicationsNotInitializedState(),
      onboardingQuestionnaireState: OnboardingQuestionnaireNotInitializedState(),
      actionPlanState: ActionPlanNotInitializedState(),
      actionPlanDeclarationState: ActionPlanDeclarationNotInitializedState(),
      fonctionnalitesState: FonctionnalitesNotInitializedState(),
      repriseCompteInviteState: RepriseCompteInviteNotInitializedState(),
      structuresAccompagnementState: StructuresAccompagnementNotInitializedState(),
      tooManyRequestsState: TooManyRequestsState(),
      orientationQuestionsState: OrientationQuestionsNotInitializedState(),
      orientationExplorationState: OrientationExplorationNotInitializedState(),
      orientationFavorisState: OrientationFavorisNotInitializedState(),
      /*AUTOGENERATE-REDUX-APP-STATE-FACTORY*/
    );
  }

  @override
  List<Object?> get props => [
    featureFlipState,
    deepLinkState,
    userActionDetailsState,
    userActionCreateState,
    userActionCreatePendingState,
    userActionUpdateState,
    userActionDeleteState,
    createDemarcheState,
    searchDemarcheState,
    updateDemarcheState,
    detailsJeuneState,
    chatStatusState,
    chatState,
    offreEmploiDetailsState,
    offreEmploiFavorisIdsState,
    favoriUpdateState,
    searchLocationState,
    searchMetierState,
    loginState,
    rendezvousDetailsState,
    immersionDetailsState,
    offreEmploiAlerteCreateState,
    immersionAlerteCreateState,
    alerteListState,
    alerteDeleteState,
    serviceCiviqueDetailState,
    suppressionCompteState,
    demoState,
    campagneState,
    piecesJointesState,
    previewFileState,
    chatBrouillonState,
    chatPartageState,
    tutorialState,
    preferencesState,
    preferencesUpdateState,
    ratingState,
    suggestionsRechercheState,
    traiterSuggestionRechercheState,
    eventListState,
    rechercheEmploiState,
    rechercheImmersionState,
    rechercheServiceCiviqueState,
    rechercheEvenementEmploiState,
    recherchesRecentesState,
    contactImmersionState,
    accueilState,
    cvState,
    evenementEmploiDetailsState,
    thematiquesDemarcheState,
    topDemarcheState,
    sessionMiloDetailsState,
    connectivityState,
    monSuiviState,
    preferredLoginModeState,
    onboardingState,
    firstLaunchOnboardingState,
    messageImportantState,
    matchingDemarcheState,
    cguState,
    dateConsultationOffreState,
    inAppFeedbackState,
    inAppNotificationsState,
    dateConsultationNotificationState,
    dateConsultationActualiteMissionLocaleState,
    remoteCampagneAccueilState,
    autoInscriptionState,
    offresSuiviesState,
    comptageDesHeuresState,
    iaFtSuggestionsState,
    createDemarcheBatchState,
    ftIaTutorialState,
    actualiteMissionLocaleState,
    autoDesinscriptionState,
    themeState,
    softUpdateState,
    criteresRecherchePersistState,
    communicationsState,
    onboardingQuestionnaireState,
    actionPlanState,
    actionPlanDeclarationState,
    fonctionnalitesState,
    repriseCompteInviteState,
    structuresAccompagnementState,
    tooManyRequestsState,
    orientationQuestionsState,
    orientationExplorationState,
    orientationFavorisState,
    /*AUTOGENERATE-REDUX-APP-STATE-EQUATABLE*/
  ];

  @override
  bool? get stringify => true;
}

extension AppStateUser on AppState {
  User? user() {
    final loginState = this.loginState;
    if (loginState is LoginSuccessState) {
      return loginState.user;
    }
    return null;
  }

  bool isMiloLoginMode() => user()?.loginMode.isMiLo() ?? false;

  bool isPeLoginMode() => user()?.loginMode.isPe() ?? false;

  bool isInviteLoginMode() => user()?.loginMode.isInvite() ?? false;

  Accompagnement accompagnement() => user()?.accompagnement ?? Accompagnement.cej;

  String? userId() => user()?.id;

  bool hasPlanAction() => isInviteLoginMode() || fonctionnalitesState.actives.contains(Fonctionnalite.planAction);

  bool hasOrientation() => configurationState.getBrand().isCej;

  bool isFonctionnalitesResolved() => isInviteLoginMode() || fonctionnalitesState.isResolved;

  bool hasMonSuivi() {
    final user = this.user();
    if (user == null || user.loginMode.isInvite()) return false;
    if (user.accompagnement == Accompagnement.ftEspaceCandidat) return false;
    if (user.accompagnement == Accompagnement.avenirPro) return false;
    return true;
  }

  bool hasChat() {
    final user = this.user();
    if (user == null || user.loginMode.isInvite()) return false;
    if (user.accompagnement == Accompagnement.ftDemandeurDEmploi) return false;
    if (user.accompagnement == Accompagnement.ftEspaceCandidat) return false;
    return true;
  }

  OnboardingStepsVisibility onboardingStepsVisibility() {
    return OnboardingStepsVisibility(
      withMessageStep: hasChat(),
      withPlanActionStep: hasPlanAction(),
      withActionStep: hasMonSuivi(),
    );
  }
}
