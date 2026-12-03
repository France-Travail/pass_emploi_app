import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_state.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/tutorial/tutorial_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/cgu.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/tutorial/tutorial.dart';
import 'package:pass_emploi_app/models/version.dart';
import 'package:pass_emploi_app/presentation/main_page_view_model.dart';
import 'package:pass_emploi_app/presentation/router_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/utils/platform.dart';
import 'package:redux/redux.dart';

import '../doubles/fixtures.dart';
import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  test('RouterPageViewModel.create when login not initialized should display splash screen', () {
    final store = givenState().store();

    final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

    expect(viewModel.routerPageDisplayState, RouterPageDisplayState.splash);
  });

  test('…with login initialized and onboarding not initialized should display splash screen', () {
    final store = givenState().loggedIn().withFirstLaunchNotInitializedState().store();

    final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

    expect(viewModel.routerPageDisplayState, RouterPageDisplayState.splash);
  });

  group("RouterPageViewModel.create when user not logged in…", () {
    test('…with first launch onboarding should display onboarding page', () {
      final store =
          givenState() //
              .copyWith(loginState: UserNotLoggedInState())
              .withFirstLaunchOnboardingSuccessState(true)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.onboarding);
    });

    test('…with first launch onboarding on pass emploi should display login page', () {
      final store =
          givenState(passEmploiConfiguration()) //
              .copyWith(loginState: UserNotLoggedInState())
              .withFirstLaunchOnboardingSuccessState(true)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.login);
    });

    test('…without first launch onboarding should display login page', () {
      final store = givenState()
          .copyWith(loginState: UserNotLoggedInState())
          .withFirstLaunchOnboardingSuccessState(false)
          .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.login);
    });

    test('…with not logged state in should display login page', () {
      final store =
          givenState() //
              .copyWith(loginState: UserNotLoggedInState())
              .withFirstLaunchOnboardingSuccessState(false)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.login);
    });

    test('…with not logged state in should display login page', () {
      final store =
          givenState() //
              .copyWith(loginState: UserNotLoggedInState())
              .withFirstLaunchOnboardingSuccessState(false)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.login);
    });

    test('…with login loading state should display login page', () {
      final store =
          givenState() //
              .copyWith(loginState: LoginLoadingState())
              .withFirstLaunchOnboardingSuccessState(false)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.login);
    });

    test('…with login failure state should display login page', () {
      final store = givenState()
          .copyWith(loginState: LoginGenericFailureState(''))
          .withFirstLaunchOnboardingSuccessState(false)
          .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.login);
    });
  });

  group("RouterPageViewModel.create when user logged in…", () {
    test('…with first launch onboarding should not display onboarding page', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(true)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
    });

    test('…and deep link not set should display main page with accueil display state', () {
      final store = givenState()
          .loggedIn()
          .withFirstLaunchOnboardingSuccessState(false)
          .withDeepLink(NotInitializedDeepLinkState())
          .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.accueil);
    });

    test('…and deep link is set to mon suivi should display main page with monSuivi display state', () {
      final store = givenState()
          .loggedIn()
          .withFirstLaunchOnboardingSuccessState(false)
          .withHandleDeepLink(MonSuiviDeepLink())
          .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.monSuivi);
    });

    test('…and deep link is set to rendezvous should display main page with accueil display state', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(RendezvousDeepLink('id'))
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.accueil);
    });

    test('…and deep link is set to Detail Session Milo should display main page with accueil display state', () {
      final store = givenState()
          .loggedInMiloUser()
          .withFirstLaunchOnboardingSuccessState(false)
          .deeplinkToSessionMilo('1')
          .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.accueil);
    });

    test('…and deep link is set to action should display main page with accueil display state', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(ActionDeepLink('id'))
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.accueil);
    });

    test('…and deep link is set to offres enregistrees should display main page with accueil display state', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(OffresEnregistreesDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.mainPageDisplayState, MainPageDisplayState.solutionsOffresEnregistrees);
    });

    test('…and deep link is set to alertes should display main page with accueil display state', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(AlertesDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.solutionsAlertes);
    });

    test(
      '…and deep link is set to actualisation pole emploi should display main page with actualisation pole emploi',
      () {
        final store =
            givenState() //
                .loggedIn()
                .withFirstLaunchOnboardingSuccessState(false)
                .withHandleDeepLink(ActualisationPeDeepLink())
                .store();

        final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

        expect(viewModel.mainPageDisplayState, MainPageDisplayState.actualisationPoleEmploi);
      },
    );

    test('…and deep link is set to chat should display main page with chat display state', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(NouveauMessageDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.chat);
    });

    test("POC assistant IA : le lien interne de l'assistant ouvre Messages sur son onglet", () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(PocAssistantDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.chatAssistant);
    });

    test("POC assistant IA : le lien interne de l'accueil ramène sur l'accueil", () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(PocAccueilDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.accueil);
    });

    test("POC assistant IA : un invité n'a pas l'onglet Messages, le lien de l'assistant le laisse sur l'accueil", () {
      final store =
          givenState() //
              .copyWith(
                loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej),
              )
              .withFirstLaunchOnboardingSuccessState(false)
              .withOnboardingQuestionnaire(finished: true)
              .withHandleDeepLink(PocAssistantDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.accueil);
    });

    test('…and deep link is set to recherche should display main page with recherche', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(RechercheDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.mainPageDisplayState, MainPageDisplayState.solutionsRecherche);
    });

    test('…and deep link is set to alertes should display main page with alertes', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(AlertesDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.mainPageDisplayState, MainPageDisplayState.solutionsAlertes);
    });

    test('…and deep link is set to event list should display main page with event list display state', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withHandleDeepLink(EventListDeepLink())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
      expect(viewModel.mainPageDisplayState, MainPageDisplayState.evenements);
    });

    test('should show tutorial if user did not read it yet', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .copyWith(tutorialState: ShowTutorialState(Tutorial.milo))
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.tutorial);
    });

    test('should show cgu if user has never accepted them', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withCguNeverAccepted()
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.cgu);
    });

    test('should show cgu if user has accepted an older version', () {
      final store =
          givenState() //
              .loggedIn()
              .withFirstLaunchOnboardingSuccessState(false)
              .withCguUpdateRequired(Cgu(lastUpdate: DateTime(2022), changes: []))
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.cgu);
    });

    test('should show CGU when user is logged in as invite and never accepted them', () {
      final store =
          givenState() //
              .copyWith(loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej))
              .withFirstLaunchOnboardingSuccessState(false)
              .withCguNeverAccepted()
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.cgu);
    });

    test('should show CGU update when user is logged in as invite and CGU were updated', () {
      final store =
          givenState() //
              .copyWith(loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej))
              .withFirstLaunchOnboardingSuccessState(false)
              .withCguUpdateRequired(Cgu(lastUpdate: DateTime(2022), changes: []))
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.cgu);
    });

    test('should show onboarding questionnaire when user is logged in as invite and questionnaire unfinished', () {
      final store =
          givenState() //
              .copyWith(loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej))
              .withFirstLaunchOnboardingSuccessState(false)
              .withOnboardingQuestionnaire(finished: false)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.onboardingQuestionnaire);
    });

    test('should show main when user is logged in as invite and onboarding finished', () {
      final store =
          givenState() //
              .copyWith(loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej))
              .withFirstLaunchOnboardingSuccessState(false)
              .withOnboardingQuestionnaire(finished: true)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
    });

    test('should show tutorial when invite onboarding is finished and tutorial is pending', () {
      final store =
          givenState() //
              .copyWith(loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej))
              .withFirstLaunchOnboardingSuccessState(false)
              .withOnboardingQuestionnaire(finished: true)
              .copyWith(tutorialState: ShowTutorialState(Tutorial.milo))
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.tutorial);
    });

    test('should show splash when onboarding questionnaire is not initialized', () {
      final store =
          givenState() //
              .copyWith(loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej))
              .withFirstLaunchOnboardingSuccessState(false)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.splash);
    });

    test('should not wait for the back when user is invite, so an offline invite still gets the questionnaire', () {
      final store =
          givenState() //
              .copyWith(loginState: successUserState(loginMode: LoginMode.INVITE, accompagnement: Accompagnement.cej))
              .withFirstLaunchOnboardingSuccessState(false)
              .withFonctionnalitesNotInitialized()
              .withOnboardingQuestionnaire(finished: false)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.onboardingQuestionnaire);
    });
  });

  group("RouterPageViewModel.create when user is in the pilot region…", () {
    test('…should show splash while fonctionnalites are not resolved yet', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withFonctionnalitesNotInitialized()
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.splash);
    });

    test('…should show cgu before waiting for fonctionnalites', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withFonctionnalitesNotInitialized()
              .withCguNeverAccepted()
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.cgu);
    });

    test('…should show onboarding questionnaire when PLAN_ACTION is active and questionnaire unfinished', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withPlanActionFonctionnalite()
              .withOnboardingQuestionnaire(finished: false)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.onboardingQuestionnaire);
    });

    test('…should show splash when PLAN_ACTION is active but questionnaire is not initialized yet', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withPlanActionFonctionnalite()
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.splash);
    });

    test('…should show main when PLAN_ACTION is active and plan could not be fetched, so the app stays usable', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withPlanActionFonctionnalite()
              .copyWith(actionPlanState: ActionPlanFailureState())
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
    });

    test('…should show main when PLAN_ACTION is active and questionnaire is finished', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withPlanActionFonctionnalite()
              .withOnboardingQuestionnaire(finished: true)
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
    });

    test('…should show tutorial after the questionnaire when it is pending', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withPlanActionFonctionnalite()
              .withOnboardingQuestionnaire(finished: true)
              .copyWith(tutorialState: ShowTutorialState(Tutorial.milo))
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.tutorial);
    });
  });

  group("RouterPageViewModel.create when user is outside the pilot region…", () {
    test('…should show main without any questionnaire', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withoutFonctionnalites()
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
    });

    test('…should show main when the fonctionnalites call failed, closed by default', () {
      final store =
          givenState() //
              .loggedInMiloUser()
              .withFirstLaunchOnboardingSuccessState(false)
              .withFonctionnalitesFailure()
              .store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.routerPageDisplayState, RouterPageDisplayState.main);
    });
  });

  group("RouterPageViewModel.create when user comes from deep link", () {
    test("it does nothing when the version is same", () {
      final store = givenState(
        configuration(version: Version(1, 0, 0)),
      ).withHandleDeepLink(NouvellesFonctionnalitesDeepLink(lastVersion: Version(1, 0, 0))).store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.storeUrl, isNull);
    });

    test("it does nothing when the version is greater", () {
      final store = givenState(
        configuration(version: Version(1, 2, 3)),
      ).withHandleDeepLink(NouvellesFonctionnalitesDeepLink(lastVersion: Version(1, 0, 0))).store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.storeUrl, isNull);
    });

    test("it redirect to the android store when the version is too old", () {
      final store = givenState(
        configuration(version: Version(1, 0, 0)),
      ).withHandleDeepLink(NouvellesFonctionnalitesDeepLink(lastVersion: Version(2, 1, 2))).store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.storeUrl, 'market://details?id=fr.fabrique.social.gouv.passemploi');
    });

    test("it redirect to the ios store when the version is too old", () {
      final store = givenState(
        configuration(version: Version(1, 0, 0)),
      ).withHandleDeepLink(NouvellesFonctionnalitesDeepLink(lastVersion: Version(2, 1, 2))).store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.storeUrl, 'itms-apps://itunes.apple.com/app/apple-store/id1581603519');
    });

    test("on open CEJ store deep link, it redirects to the CEJ android store whatever the brand", () {
      final store = givenState(
        configuration(brand: Brand.passEmploi),
      ).withHandleDeepLink(OuvrirStoreCejDeepLink()).store();

      final viewModel = RouterPageViewModel.create(store, Platform.ANDROID);

      expect(viewModel.storeUrl, 'market://details?id=fr.fabrique.social.gouv.passemploi');
    });

    test("on open CEJ store deep link, it redirects to the CEJ ios store whatever the brand", () {
      final store = givenState(
        configuration(brand: Brand.passEmploi),
      ).withHandleDeepLink(OuvrirStoreCejDeepLink()).store();

      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      expect(viewModel.storeUrl, 'itms-apps://itunes.apple.com/app/apple-store/id1581603519');
    });

    test("on app store opened, it resets the deeplink state", () {
      final store = StoreSpy();
      final viewModel = RouterPageViewModel.create(store, Platform.IOS);

      // When
      viewModel.onAppStoreOpened();

      // Then
      expect(store.dispatchedAction, isA<ResetDeeplinkAction>());
    });
  });

  test('2 RouterPageViewModel with same login states and deep link state should be equal', () {
    withClock(Clock.fixed(DateTime(2022)), () {
      final state1 = AppState.initialState().copyWith(
        loginState: successMiloUserState(),
        deepLinkState: HandleDeepLinkState(NouveauMessageDeepLink(), DeepLinkOrigin.pushNotification),
      );
      final store1 = Store<AppState>(reducer, initialState: state1);

      final state2 = AppState.initialState().copyWith(
        loginState: successMiloUserState(),
        deepLinkState: HandleDeepLinkState(NouveauMessageDeepLink(), DeepLinkOrigin.pushNotification),
      );
      final store2 = Store<AppState>(reducer, initialState: state2);

      final viewModel1 = RouterPageViewModel.create(store1, Platform.ANDROID);
      final viewModel2 = RouterPageViewModel.create(store2, Platform.ANDROID);

      expect(viewModel1 == viewModel2, true);
    });
  });

  test('2 RouterPageViewModel with same login states and different deep link should be different', () {
    final state1 = AppState.initialState().copyWith(
      loginState: successMiloUserState(),
      deepLinkState: HandleDeepLinkState(NouveauMessageDeepLink(), DeepLinkOrigin.pushNotification),
    );
    final store1 = Store<AppState>(reducer, initialState: state1);

    final state2 = AppState.initialState().copyWith(
      loginState: successMiloUserState(),
      deepLinkState: HandleDeepLinkState(ActionDeepLink('id'), DeepLinkOrigin.pushNotification),
    );
    final store2 = Store<AppState>(reducer, initialState: state2);

    final viewModel1 = RouterPageViewModel.create(store1, Platform.ANDROID);
    final viewModel2 = RouterPageViewModel.create(store2, Platform.ANDROID);

    expect(viewModel1 == viewModel2, false);
  });

  test(
    '2 RouterPageViewModel with same login states and same deep link but different deep link date should be different',
    () {
      final state1 = AppState.initialState().copyWith(
        loginState: successMiloUserState(),
        deepLinkState: HandleDeepLinkState(NouveauMessageDeepLink(), DeepLinkOrigin.pushNotification),
      );
      final store1 = Store<AppState>(reducer, initialState: state1);

      final state2 = AppState.initialState().copyWith(
        loginState: successMiloUserState(),
        deepLinkState: HandleDeepLinkState(NouveauMessageDeepLink(), DeepLinkOrigin.pushNotification),
      );
      final store2 = Store<AppState>(reducer, initialState: state2);

      final viewModel1 = RouterPageViewModel.create(store1, Platform.ANDROID);
      final viewModel2 = RouterPageViewModel.create(store2, Platform.ANDROID);

      expect(viewModel1 == viewModel2, false);
    },
  );
}
