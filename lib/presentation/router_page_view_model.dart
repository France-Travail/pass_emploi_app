import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/cgu/cgu_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_state.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/features/tutorial/tutorial_state.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/presentation/main_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/external_links.dart';
import 'package:pass_emploi_app/utils/platform.dart';
import 'package:pass_emploi_app/utils/store_extensions.dart';
import 'package:redux/redux.dart';

enum RouterPageDisplayState {
  splash,
  onboarding,
  login,
  cgu,
  main,
  tutorial,
  onboardingQuestionnaire,
}

class RouterPageViewModel extends Equatable {
  final RouterPageDisplayState routerPageDisplayState;
  final MainPageDisplayState mainPageDisplayState;
  final int deepLinkKey;
  final String? storeUrl;
  final String? migrationParcoursEmploiUrl;
  final Function() onAppStoreOpened;

  RouterPageViewModel({
    required this.routerPageDisplayState,
    required this.mainPageDisplayState,
    required this.deepLinkKey,
    required this.storeUrl,
    required this.migrationParcoursEmploiUrl,
    required this.onAppStoreOpened,
  });

  static RouterPageViewModel create(Store<AppState> store, Platform platform) {
    return RouterPageViewModel(
      routerPageDisplayState: _routerPageDisplayState(store),
      mainPageDisplayState: _toMainPageDisplayState(store),
      deepLinkKey: store.state.deepLinkState.deepLinkOpenedAt.hashCode,
      storeUrl: _storeUrl(store, platform),
      migrationParcoursEmploiUrl: _migrationParcoursEmploiUrl(store, platform),
      onAppStoreOpened: () => store.dispatch(ResetDeeplinkAction()),
    );
  }

  @override
  List<Object?> get props => [mainPageDisplayState, routerPageDisplayState, deepLinkKey];
}

String? _storeUrl(Store<AppState> store, Platform platform) {
  if (store.getDeepLinkAs<OuvrirStoreCejDeepLink>() != null) {
    return platform.getAppStoreUrl(Brand.cej);
  }
  final Brand brand = store.state.configurationState.configuration?.brand ?? Brand.brand;
  final lastVersion = store.getDeepLinkAs<NouvellesFonctionnalitesDeepLink>()?.lastVersion;
  if (lastVersion != null) {
    final appVersion = store.state.configurationState.configuration?.version;
    if (appVersion != null && appVersion < lastVersion) {
      return platform.getAppStoreUrl(brand);
    }
  }
  return null;
}

String? _migrationParcoursEmploiUrl(Store<AppState> store, Platform platform) {
  final deepLink = store.getDeepLinkAs<MigrationParcoursEmploiDeepLink>();
  if (deepLink != null) {
    return ExternalLinks.parcoursEmploi(platform.isAndroid);
  }
  return null;
}

RouterPageDisplayState _routerPageDisplayState(Store<AppState> store) {
  final loginState = store.state.loginState;
  final tutoState = store.state.tutorialState;
  final onboardingState = store.state.firstLaunchOnboardingState;
  final cguState = store.state.cguState;
  final onboardingQuestionnaireState = store.state.onboardingQuestionnaireState;

  if (loginState is LoginNotInitializedState || onboardingState is FirstLaunchOnboardingNotInitializedState) {
    return RouterPageDisplayState.splash;
  }

  if (loginState is LoginSuccessState) {
    if (cguState is CguNeverAcceptedState || cguState is CguUpdateRequiredState) {
      return RouterPageDisplayState.cgu;
    }
    if (!store.state.isFonctionnalitesResolved()) {
      return RouterPageDisplayState.splash;
    }
    if (store.state.hasPlanAction()) {
      if (onboardingQuestionnaireState is OnboardingQuestionnaireNotInitializedState) {
        // When the plan cannot be fetched, the app stays usable: the accueil offers to retry.
        if (store.state.actionPlanState is! ActionPlanFailureState) return RouterPageDisplayState.splash;
      } else if (onboardingQuestionnaireState is! OnboardingQuestionnaireSuccessState ||
          !onboardingQuestionnaireState.finished) {
        return RouterPageDisplayState.onboardingQuestionnaire;
      }
    }
    if (tutoState is ShowTutorialState) {
      return RouterPageDisplayState.tutorial;
    }
    return RouterPageDisplayState.main;
  }

  // Les écrans de découverte du premier lancement sont propres au CEJ : pass emploi ouvre directement la connexion.
  final isCej = store.state.configurationState.getBrand().isCej;
  if (isCej && onboardingState is FirstLaunchOnboardingSuccessState && onboardingState.showOnboarding) {
    return RouterPageDisplayState.onboarding;
  }

  return RouterPageDisplayState.login;
}

MainPageDisplayState _toMainPageDisplayState(Store<AppState> store) {
  final deepLink = store.getDeepLink();
  if (deepLink != null) {
    final displayState = _toMainPageDisplayStateByDeepLink(deepLink);
    if (store.state.isInviteLoginMode() &&
        (displayState == MainPageDisplayState.monSuivi ||
            displayState == MainPageDisplayState.chat ||
            displayState == MainPageDisplayState.chatActualiteMissionLocale)) {
      return MainPageDisplayState.accueil;
    }
    // POC « assistant IA » : l'onglet « Lumo » n'existe qu'en mode démo.
    if (displayState == MainPageDisplayState.lumo && !store.state.demoState) {
      return MainPageDisplayState.accueil;
    }
    return displayState;
  }
  return MainPageDisplayState.accueil;
}

MainPageDisplayState _toMainPageDisplayStateByDeepLink(DeepLink deepLink) {
  return switch (deepLink) {
    ActualisationPeDeepLink() => MainPageDisplayState.actualisationPoleEmploi,
    MonSuiviDeepLink() => MainPageDisplayState.monSuivi,
    NouveauMessageDeepLink() => MainPageDisplayState.chat,
    ActualiteMissionLocaleDeepLink() => MainPageDisplayState.chatActualiteMissionLocale,
    PocAssistantDeepLink() => MainPageDisplayState.lumo,
    EventListDeepLink() => MainPageDisplayState.evenements,
    EventSearchDeepLink() => MainPageDisplayState.evenementsRecherche,
    RechercheDeepLink() => MainPageDisplayState.solutionsRecherche,
    OffresEnregistreesDeepLink() => MainPageDisplayState.solutionsOffresEnregistrees,
    AlertesDeepLink() => MainPageDisplayState.solutionsAlertes,
    _ => MainPageDisplayState.accueil,
  };
}
