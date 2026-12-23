import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/auth/auth_access_token_retriever.dart';
import 'package:pass_emploi_app/auth/auth_wrapper.dart';
import 'package:pass_emploi_app/auth/authenticator.dart';
import 'package:pass_emploi_app/models/criteres_recherche_utilisateur.dart';
import 'package:pass_emploi_app/models/demarche_ia_dto.dart';
import 'package:pass_emploi_app/models/communications.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/matching_demarche_du_referentiel.dart';
import 'package:pass_emploi_app/models/offre_dto.dart';
import 'package:pass_emploi_app/models/onboarding.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/push/push_notification_manager.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:pass_emploi_app/repositories/actualite_mission_locale_repository.dart';
import 'package:pass_emploi_app/repositories/auto_desinscription_repository.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';
import 'package:pass_emploi_app/repositories/communications_repository.dart';
import 'package:pass_emploi_app/repositories/comptage_des_heures_repository.dart';
import 'package:pass_emploi_app/repositories/configuration_application_repository.dart';
import 'package:pass_emploi_app/repositories/criteres_recherche_persist_repository.dart';
import 'package:pass_emploi_app/repositories/date_consultation_actualite_mission_locale_repository.dart';
import 'package:pass_emploi_app/repositories/date_consultation_notification_repository.dart';
import 'package:pass_emploi_app/repositories/date_consultation_offre_repository.dart';
import 'package:pass_emploi_app/repositories/derniere_offre_consultee_repository.dart';
import 'package:pass_emploi_app/repositories/cgu/cgu_repository.dart';
import 'package:pass_emploi_app/repositories/details_jeune/details_jeune_repository.dart';
import 'package:pass_emploi_app/repositories/developer_option_repository.dart';
import 'package:pass_emploi_app/repositories/evenement_emploi/evenement_emploi_repository.dart';
import 'package:pass_emploi_app/repositories/evenement_engagement/evenement_engagement_repository.dart';
import 'package:pass_emploi_app/repositories/favoris/get_favoris_repository.dart';
import 'package:pass_emploi_app/repositories/first_launch_onboarding_repository.dart';
import 'package:pass_emploi_app/repositories/fonctionnalites_repository.dart';
import 'package:pass_emploi_app/repositories/ia_ft_suggestions_repository.dart';
import 'package:pass_emploi_app/repositories/immersion/immersion_details_repository.dart';
import 'package:pass_emploi_app/repositories/in_app_feedback_repository.dart';
import 'package:pass_emploi_app/repositories/in_app_notifications_repository.dart';
import 'package:pass_emploi_app/repositories/invite_prenom_repository.dart';
import 'package:pass_emploi_app/repositories/matching_demarche_repository.dart';
import 'package:pass_emploi_app/repositories/module_feedback_repository.dart';
import 'package:pass_emploi_app/repositories/mon_suivi_repository.dart';
import 'package:pass_emploi_app/repositories/offre_emploi/offre_emploi_details_repository.dart';
import 'package:pass_emploi_app/repositories/offres_suivies_repository.dart';
import 'package:pass_emploi_app/repositories/onboarding_questionnaire_repository.dart';
import 'package:pass_emploi_app/repositories/onboarding_repository.dart';
import 'package:pass_emploi_app/repositories/piece_jointe_repository.dart';
import 'package:pass_emploi_app/repositories/preferences_repository.dart';
import 'package:pass_emploi_app/repositories/preferred_login_mode_repository.dart';
import 'package:pass_emploi_app/repositories/remote_campagne_accueil_repository.dart';
import 'package:pass_emploi_app/repositories/remote_config_repository.dart';
import 'package:pass_emploi_app/repositories/rendezvous/rendezvous_repository.dart';
import 'package:pass_emploi_app/repositories/service_civique/service_civique_details_repository.dart';
import 'package:pass_emploi_app/repositories/session_milo_repository.dart';
import 'package:pass_emploi_app/repositories/soft_update_repository.dart';
import 'package:pass_emploi_app/repositories/theme_repository.dart';
import 'package:pass_emploi_app/repositories/tutorial_repository.dart';
import 'package:pass_emploi_app/repositories/user_action_pending_creation_repository.dart';
import 'package:pass_emploi_app/repositories/user_action_repository.dart';
import 'package:pass_emploi_app/usecases/piece_jointe/piece_jointe_use_case.dart';
import 'package:pass_emploi_app/utils/compress_image.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';
import 'package:pass_emploi_app/wrappers/connectivity_wrapper.dart';

import 'package:pass_emploi_app/repositories/reprise_compte_invite_repository.dart';
import 'package:pass_emploi_app/repositories/structures_accompagnement_repository.dart';
import 'package:pass_emploi_app/repositories/orientation_questions_repository.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_exploration_repository.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_favoris_repository.dart';
/*AUTOGENERATE-REDUX-TEST-MOCKS-REPOSITORY-IMPORT*/

import 'dio_mock.dart';
import 'fixtures.dart';

class MockAuthenticator extends Mock implements Authenticator {
  MockAuthenticator() {
    when(() => reportInterruptedAppAuthFlowIfPresent()).thenAnswer((_) async {});
  }

  static MockAuthenticator successful() {
    final authenticator = MockAuthenticator();
    registerFallbackValue(AuthenticationMode.SIMILO);
    when(() => authenticator.login(any())).thenAnswer((_) async => SuccessAuthenticatorResponse());
    return authenticator;
  }
}

class MockAuthWrapper extends Mock implements AuthWrapper {}

class MockAuthAccessTokenRetriever extends Mock implements AuthAccessTokenRetriever {
  void withAccessToken() {
    when(() => accessToken()).thenAnswer((_) async => 'accessToken');
  }

  void throwException() {
    when(() => accessToken()).thenThrow(Exception());
  }
}

class MockDetailsJeuneRepository extends Mock implements DetailsJeuneRepository {
  MockDetailsJeuneRepository() {
    when(() => get(any())).thenAnswer((_) async => null);
  }
}

class MockCguRepository extends Mock implements CguRepository {
  MockCguRepository() {
    when(() => get(any(), isInvite: any(named: 'isInvite'))).thenAnswer((_) async => null);
  }
}

class MockGetFavorisRepository extends Mock implements GetFavorisRepository {
  MockGetFavorisRepository() {
    when(() => getFavoris(any())).thenAnswer((_) async => []);
  }
}

class MockServiceCiviqueDetailRepository extends Mock implements ServiceCiviqueDetailRepository {}

class MockImmersionDetailsRepository extends Mock implements ImmersionDetailsRepository {}

class MockOffreEmploiDetailsRepository extends Mock implements OffreEmploiDetailsRepository {}

class MockMatomoTracker extends Mock implements PassEmploiMatomoTracker {
  MockMatomoTracker() {
    when(() => setOptOut(optOut: any(named: 'optOut'))).thenAnswer((_) async => true);
  }
}

class MockTutorialRepository extends Mock implements TutorialRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {
  MockFlutterSecureStorage() {
    when(() => read(key: any(named: "key"))).thenAnswer((_) async => null);
    when(
      () => write(
        key: any(named: "key"),
        value: any(named: "value"),
      ),
    ).thenAnswer((_) async {});
    when(() => delete(key: any(named: "key"))).thenAnswer((_) async {});
    when(() => readAll()).thenAnswer((_) async => {});
  }

  void withAnyRead(String? value) {
    when(() => read(key: any(named: "key"))).thenAnswer((_) async => value);
  }
}

class MockSecteurActiviteQueryMapper extends Mock implements SecteurActiviteQueryMapper {}

class MockEvenementEmploiTypeQueryMapper extends Mock implements EvenementEmploiTypeQueryMapper {}

class MockPieceJointeSaver extends Mock implements PieceJointeSaver {
  void mockSaveFile() {
    registerFallbackValue(DioFakeResponse());
    when(
      () => saveFile(
        fileName: any(named: "fileName"),
        fileId: any(named: "fileId"),
        response: any(named: "response"),
      ),
    ).thenAnswer((_) async => "saved_path");
  }
}

class MockFirebaseInstanceIdGetter extends Mock implements FirebaseInstanceIdGetter {
  void mockGetFirebaseInstanceId() {
    when(() => getFirebaseInstanceId()).thenAnswer((_) async => "firebaseId");
  }
}

class MockPushNotificationManager extends Mock implements PushNotificationManager {
  void mockGetToken() {
    when(() => getToken()).thenAnswer((_) async => "token");
  }

  void mockHasNotificationBeenRequested(bool value) {
    when(() => hasNotificationBeenRequested()).thenAnswer((invocation) async => value);
  }

  void mockRequestPermission() {
    when(() => requestPermission()).thenAnswer((invocation) async {});
  }

  void mockOpenAppSettings() {
    when(() => openAppSettings()).thenAnswer((invocation) async {});
  }
}

class MockSessionMiloRepository extends Mock implements SessionMiloRepository {
  void mockGetListSuccess() {
    when(
      () => getList(
        userId: any(named: "userId"),
        filtrerEstInscrit: any(named: "filtrerEstInscrit"),
      ),
    ).thenAnswer((_) async => [mockSessionMilo()]);
  }

  void mockGetListFailure() {
    when(
      () => getList(
        userId: any(named: "userId"),
        filtrerEstInscrit: any(named: "filtrerEstInscrit"),
      ),
    ).thenAnswer((_) async => null);
  }

  void mockGetDetailsFailure() {
    when(
      () => getDetails(
        sessionId: any(named: "sessionId"),
        userId: any(named: "userId"),
      ),
    ).thenAnswer((_) async => null);
  }

  void mockGetDetailsSuccess() {
    when(
      () => getDetails(
        sessionId: any(named: "sessionId"),
        userId: any(named: "userId"),
      ),
    ).thenAnswer((_) async => mockSessionMiloDetails());
  }
}

class MockCacheStore extends Mock implements CacheStore {}

class MockConnectivityWrapper extends Mock implements ConnectivityWrapper {}

class MockMonSuiviRepository extends Mock implements MonSuiviRepository {}

class MockUserActionPendingCreationRepository extends Mock implements UserActionPendingCreationRepository {
  MockUserActionPendingCreationRepository() {
    registerFallbackValue(mockUserActionCreateRequest());
    when(() => getPendingActionCount()).thenAnswer((_) async => 0);
    when(() => save(any())).thenAnswer((_) async => 0);
    when(() => load()).thenAnswer((_) async => []);
  }
}

class MockRendezvousRepository extends Mock implements RendezvousRepository {}

class MockUserActionRepository extends Mock implements UserActionRepository {}

class MockEvenementEngagementRepository extends Mock implements EvenementEngagementRepository {}

class MockInvitePrenomRepository extends Mock implements InvitePrenomRepository {
  MockInvitePrenomRepository() {
    when(() => getPrenom(any())).thenAnswer((_) async => 'Invité');
    when(() => updatePrenom(any(), any())).thenAnswer((_) async => true);
  }
}

class MockPreferredLoginModeRepository extends Mock implements PreferredLoginModeRepository {
  MockPreferredLoginModeRepository() {
    registerFallbackValue(LoginMode.MILO);
    when(() => getPreferredMode()).thenAnswer((_) async => null);
    when(() => save(any())).thenAnswer((_) async {});
  }

  void verifySaveCalled() {
    verify(() => save(any())).called(1);
  }
}

class MockOnboardingRepository extends Mock implements OnboardingRepository {
  MockOnboardingRepository() {
    registerFallbackValue(Onboarding());
    when(() => get()).thenAnswer((_) async => Onboarding());
    when(() => save(any())).thenAnswer((_) async {});
  }
}

class MockRemoteConfigRepository extends Mock implements RemoteConfigRepository {
  MockRemoteConfigRepository() {
    when(() => maxRefreshFailuresBeforeLogout()).thenReturn(20);
    when(() => tokenRefreshFirstPause()).thenReturn(Duration(seconds: 60));
    when(() => monSuiviPoleEmploiStartDateInMonths()).thenReturn(1);
    when(() => campagnesAccueil()).thenReturn([]);
    when(() => softUpdateVersion(isAndroid: any(named: 'isAndroid'))).thenReturn(null);
  }
}

class MockFirstLaunchOnboardingRepository extends Mock implements FirstLaunchOnboardingRepository {
  MockFirstLaunchOnboardingRepository() {
    when(() => showFirstLaunchOnboarding()).thenAnswer((_) async => false);
  }
}

class MockDeveloperOptionRepository extends Mock implements DeveloperOptionRepository {}

class MockImageCompressor extends Mock implements ImageCompressor {}

class MockPieceJointeUseCase extends Mock implements PieceJointeUseCase {}

class FakeMatchingDemarcheDuReferentiel extends Fake implements MatchingDemarcheDuReferentiel {}

class MockMatchingDemarcheRepository extends Mock implements MatchingDemarcheRepository {
  void withGetMatchingDemarcheDuReferentielFromCode(MatchingDemarcheDuReferentiel? matchingDemarche) {
    when(
      () => getMatchingDemarcheDuReferentielFromCode(codeQuoi: any(named: "codeQuoi")),
    ).thenAnswer((_) async => matchingDemarche);
  }
}

class MockPreferencesRepository extends Mock implements PreferencesRepository {}

class MockDateConsultationOffreRepository extends Mock implements DateConsultationOffreRepository {
  MockDateConsultationOffreRepository() {
    when(() => get()).thenAnswer((_) async => {});
    when(() => set(any(), any())).thenAnswer((_) async {});
  }
}

class FakeOffreEmploiDto extends Mock implements OffreEmploiDto {}

class MockDerniereOffreConsulteeRepository extends Mock implements DerniereOffreConsulteeRepository {
  MockDerniereOffreConsulteeRepository() {
    registerFallbackValue(FakeOffreEmploiDto());
    when(() => get()).thenAnswer((_) async => null);
    when(() => set(any())).thenAnswer((_) async {});
  }
}

class MockInAppFeedbackRepository extends Mock implements InAppFeedbackRepository {}

class MockInAppNotificationsRepository extends Mock implements InAppNotificationsRepository {}

class MockDateConsultationNotificationRepository extends Mock implements DateConsultationNotificationRepository {}

class MockRemoteCampagneAccueilRepository extends Mock implements RemoteCampagneAccueilRepository {
  MockRemoteCampagneAccueilRepository() {
    when(() => getCampagnes()).thenAnswer((_) async => []);
  }
}

class MockAutoInscriptionRepository extends Mock implements AutoInscriptionRepository {}

class MockOffresSuiviesRepository extends Mock implements OffresSuiviesRepository {
  MockOffresSuiviesRepository() {
    when(() => getOffresSuivies()).thenAnswer((_) async => []);
    when(() => getBlacklistedOffreIds()).thenAnswer((_) async => []);
  }
}

class MockComptageDesHeuresRepository extends Mock implements ComptageDesHeuresRepository {}

class MockIaFtSuggestionsRepository extends Mock implements IaFtSuggestionsRepository {
  void withGetAndReturnSuccess() {
    when(() => get(any(), any())).thenAnswer(
      (_) async => [DemarcheIaDto(codeQuoi: "codeQuoi", codePourquoi: "codePourquoi", description: "description")],
    );
  }

  void withGetAndReturnFailure() {
    when(() => get(any(), any())).thenAnswer((_) async => null);
  }
}

class MockModuleFeedbackRepository extends Mock implements ModuleFeedbackRepository {}

class MockActualiteMissionLocaleRepository extends Mock implements ActualiteMissionLocaleRepository {
  MockActualiteMissionLocaleRepository() {
    when(() => get(any())).thenAnswer((_) async => [mockActualiteMissionLocale()]);
  }
}

class MockDateConsultationActualiteMissionLocaleRepository extends Mock
    implements DateConsultationActualiteMissionLocaleRepository {
  MockDateConsultationActualiteMissionLocaleRepository() {
    when(() => get()).thenAnswer((_) async => null);
    when(() => save(any())).thenAnswer((_) async {});
  }
}

class MockAutoDesinscriptionRepository extends Mock implements AutoDesinscriptionRepository {}

class MockThemeRepository extends Mock implements ThemeRepository {
  MockThemeRepository() {
    when(() => getThemeMode()).thenAnswer((_) async => ThemeMode.system);
  }
}

class MockSoftUpdateRepository extends Mock implements SoftUpdateRepository {}

class MockCriteresRecherchePersistRepository extends Mock implements CriteresRecherchePersistRepository {
  MockCriteresRecherchePersistRepository() {
    registerFallbackValue(CriteresRechercheUtilisateur());
    when(() => get()).thenAnswer((_) async => null);
    when(() => save(any())).thenAnswer((_) async {});
  }
}

class MockCommunicationsRepository extends Mock implements CommunicationsRepository {
  MockCommunicationsRepository() {
    when(() => get(any())).thenAnswer((_) async => Communications());
  }
}

class MockOnboardingQuestionnaireRepository extends Mock implements OnboardingQuestionnaireRepository {
  MockOnboardingQuestionnaireRepository() {
    registerFallbackValue(const OnboardingQuestionnaireAnswers());
    when(() => getAnswers()).thenAnswer((_) async => const OnboardingQuestionnaireAnswers());
    when(() => saveAnswers(any())).thenAnswer((_) async {});
    when(() => isFinished()).thenAnswer((_) async => false);
    when(() => hasEverFinished()).thenAnswer((_) async => false);
    when(() => setFinished(any())).thenAnswer((_) async {});
    when(() => clear()).thenAnswer((_) async {});
  }
}

class MockActionPlanHelpRepository extends Mock implements ActionPlanHelpRepository {
  MockActionPlanHelpRepository() {
    registerFallbackValue(mockUser());
    when(
      () => initializeGuestHistory(
        any(),
        restoredSession: any(named: 'restoredSession'),
        demoPlanId: any(named: 'demoPlanId'),
      ),
    ).thenAnswer((_) async {});
    when(() => shouldShowHelp(any(), checked: any(named: 'checked'))).thenAnswer((_) async => false);
    when(() => clearFirstCheck(any())).thenAnswer((_) async {});
  }
}

class MockActionPlanRepository extends Mock implements ActionPlanRepository {
  MockActionPlanRepository() {
    registerFallbackValue(const OnboardingQuestionnaireAnswers());
    registerFallbackValue(DateTime(2026));
    when(
      () => sendDeclaration(
        any(),
        any(),
        date: any(named: 'date'),
        commentaire: any(named: 'commentaire'),
      ),
    ).thenAnswer((_) async => ActionPlanDeclarationSuccess());
    when(
      () => generate(
        any(),
        any(),
        isCurrent: any(named: 'isCurrent'),
        keepLocalProgress: any(named: 'keepLocalProgress'),
      ),
    ).thenAnswer((_) async => null);
    when(() => fetch(any(), isCurrent: any(named: 'isCurrent'))).thenAnswer((_) async => ActionPlanFetchNotFound());
    when(() => fetchQuestionnaire(any(), any())).thenAnswer((_) async => null);
    when(() => getStoredPlan()).thenAnswer((_) async => null);
    when(() => getStoredPlanId()).thenAnswer((_) async => null);
    when(() => toggleDone(any())).thenAnswer((_) async => null);
    when(() => deleteAction(any())).thenAnswer((_) async => null);
    when(() => giveFeedback(any())).thenAnswer((_) async => null);
    when(() => sendDone(any(), any(), done: any(named: 'done'))).thenAnswer((_) async => true);
    when(() => sendDelete(any(), any())).thenAnswer((_) async => true);
    when(() => clear()).thenAnswer((_) async {});
  }
}

class MockFonctionnalitesRepository extends Mock implements FonctionnalitesRepository {
  MockFonctionnalitesRepository() {
    when(() => get(any())).thenAnswer((_) async => null);
  }
}

class MockRepriseCompteInviteRepository extends Mock implements RepriseCompteInviteRepository {}

class MockStructuresAccompagnementRepository extends Mock implements StructuresAccompagnementRepository {}

class MockOrientationQuestionsRepository extends Mock implements OrientationQuestionsRepository {}

class MockOrientationExplorationRepository extends Mock implements OrientationExplorationRepository {}

class MockOrientationFavorisRepository extends Mock implements OrientationFavorisRepository {}
/*AUTOGENERATE-REDUX-TEST-MOCKS-REPOSITORY-DECLARATION*/
