import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/accueil/accueil_actions.dart';
import 'package:pass_emploi_app/features/accueil/accueil_state.dart';
import 'package:pass_emploi_app/features/communications/communications_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_state.dart';
import 'package:pass_emploi_app/features/in_app_notifications/in_app_notifications_state.dart';
import 'package:pass_emploi_app/features/rating/rating_state.dart';
import 'package:pass_emploi_app/features/remote_campagne_accueil/remote_campagne_accueil_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/onboarding.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/presentation/accueil/accueil_item.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/iterable_extensions.dart';
import 'package:pass_emploi_app/utils/store_extensions.dart';
import 'package:redux/redux.dart';

class AccueilViewModel extends Equatable {
  final DisplayState displayState;
  final List<AccueilItem> items;
  final String greeting;
  final DeepLink? deepLink;
  final bool shouldResetDeeplink;
  final bool withNewNotifications;
  final bool shouldShowAllowNotifications;
  final Function() resetDeeplink;
  final Function() retry;

  AccueilViewModel({
    required this.displayState,
    required this.items,
    required this.greeting,
    required this.deepLink,
    required this.shouldResetDeeplink,
    required this.withNewNotifications,
    required this.shouldShowAllowNotifications,
    required this.resetDeeplink,
    required this.retry,
  });

  factory AccueilViewModel.create(Store<AppState> store) {
    if (store.state.hasPlanAction()) {
      return AccueilViewModel(
        displayState: DisplayState.CONTENT,
        items: const [],
        greeting: Strings.inviteAccueilGreeting(store.state.user()?.firstName),
        deepLink: _planActionDeepLink(store),
        shouldResetDeeplink: _shouldResetDeeplink(store),
        withNewNotifications: false,
        shouldShowAllowNotifications: false,
        resetDeeplink: () => store.dispatch(ResetDeeplinkAction()),
        retry: () {},
      );
    }
    return AccueilViewModel(
      displayState: _displayState(store),
      items: _items(store),
      greeting: Strings.inviteAccueilGreeting(store.state.user()?.firstName),
      deepLink: _isCreationDeepLinkForbidden(store) ? null : store.getDeepLink(),
      shouldResetDeeplink: _shouldResetDeeplink(store),
      withNewNotifications: withNewInAppNotifications(store),
      shouldShowAllowNotifications: _shouldShowAllowNotifications(store),
      resetDeeplink: () => store.dispatch(ResetDeeplinkAction()),
      retry: () => store.dispatch(AccueilRequestAction(forceRefresh: true)),
    );
  }

  @override
  List<Object?> get props => [
    displayState,
    items,
    greeting,
    deepLink,
    withNewNotifications,
  ];
}

DisplayState _displayState(Store<AppState> store) {
  return switch (store.state.accueilState) {
    AccueilSuccessState _ => DisplayState.CONTENT,
    AccueilFailureState _ => DisplayState.FAILURE,
    AccueilLoadingState _ || AccueilNotInitializedState _ => DisplayState.LOADING,
  };
}

// Sans agenda (Avenir Pro, FT sans conseiller, invité), un rappel de création n'ouvre pas le formulaire.
bool _isCreationDeepLinkForbidden(Store<AppState> store) {
  final deepLink = store.getDeepLink();
  final isCreationDeepLink = deepLink is CreationDemarcheDeepLink || deepLink is CreationActionDeepLink;
  return isCreationDeepLink && !store.state.hasMonSuivi();
}

// La campagne d'évaluation n'est chargée que par l'ancien accueil (AccueilRequestAction) : avec le plan d'action, sa
// page de questions s'ouvrirait vide. Sa notification laisse donc le jeune sur l'accueil.
DeepLink? _planActionDeepLink(Store<AppState> store) {
  if (_isCreationDeepLinkForbidden(store)) return null;
  final deepLink = store.getDeepLink();
  return deepLink is CampagneDeepLink ? null : deepLink;
}

bool _shouldResetDeeplink(Store<AppState> store) {
  final deeplinkState = store.state.deepLinkState;
  if (deeplinkState is! HandleDeepLinkState) return false;
  if (_isCreationDeepLinkForbidden(store)) return true;

  return switch (deeplinkState.deepLink) {
    AlerteDeepLink() => false,
    CreationDemarcheDeepLink() => false,
    CreationActionDeepLink() => false,
    _ => true,
  };
}

List<AccueilItem> _items(Store<AppState> store) {
  final accueilState = store.state.accueilState;
  final user = store.state.user();
  if (accueilState is! AccueilSuccessState || user == null) return [];

  return [
    _messageInformatifItem(store.state),
    _accueilZenithMessageItem(store.state),
    _errorDegradeeItem(accueilState),
    _onboardingItem(store.state),
    ...remoteCampagneAccueilItems(store, store.state),
    _ratingAppItem(store.state),
    _campagneEvaluationItem(store.state),
    _offreSuivies(store),
    _cetteSemaineItem(user, accueilState),
    ...[
      AccueilColorSeparatorItem(),
    ], // divide home colors from gradient and gray
    _prochainRendezvousItem(user, accueilState),
    _orientationItem(store.state),
    _alertesItem(accueilState),
    _suiviDesOffresItem(),
    _evenementsItem(accueilState),
  ].nonNulls.toList();
}

AccueilItem? _messageInformatifItem(AppState state) {
  final communicationsState = state.communicationsState;
  if (communicationsState is! CommunicationsSuccessState) return null;
  final messageInformatif = communicationsState.messageInformatif;
  if (messageInformatif == null) return null;
  return AccueilMessageInformatifItem(messageInformatif);
}

AccueilItem? _accueilZenithMessageItem(AppState state) {
  final accueilZenithMessage = state.featureFlipState.featureFlip.accueilZenithMessage;
  if (accueilZenithMessage == null) return null;
  return AccueilZenithMessageItem(accueilZenithMessage);
}

AccueilItem? _cetteSemaineItem(User user, AccueilSuccessState successState) {
  if (user.accompagnement == Accompagnement.avenirPro) return null;
  final cetteSemaine = successState.accueil.cetteSemaine;
  if (cetteSemaine == null) return null;
  final bool withRendezvousCount =
      user.accompagnement != Accompagnement.rsaConseilsDepartementaux || cetteSemaine.nombreRendezVous != 0;

  return AccueilCetteSemaineItem.from(
    loginMode: user.loginMode,
    rendezvousCount: withRendezvousCount ? cetteSemaine.nombreRendezVous : null,
    actionsOuDemarchesCount: cetteSemaine.nombreActionsDemarchesARealiser,
  );
}

AccueilItem? _prochainRendezvousItem(
  User user,
  AccueilSuccessState successState,
) {
  if (user.accompagnement == Accompagnement.avenirPro) return null;
  final prochainRendezVous = successState.accueil.prochainRendezVous;
  final prochaineSessionMilo = successState.accueil.prochaineSessionMilo;

  return switch ((
    prochainRendezVous?.date,
    prochaineSessionMilo?.dateDeDebut,
  )) {
    (null, null) => null,
    (null, _) => AccueilProchaineSessionMiloItem(prochaineSessionMilo!.id),
    (_, null) => AccueilProchainRendezvousItem(prochainRendezVous!.id),
    (_, _) =>
      prochainRendezVous!.date.isBefore(prochaineSessionMilo!.dateDeDebut)
          ? AccueilProchainRendezvousItem(prochainRendezVous.id)
          : AccueilProchaineSessionMiloItem(prochaineSessionMilo.id),
  };
}

AccueilItem? _evenementsItem(AccueilSuccessState successState) {
  final animations = successState.accueil.animationsCollectives
      .orEmpty()
      .map((e) => (e.id, e.date, AccueilEvenementsType.animationCollective))
      .toList();
  final sessions = successState.accueil.sessionsMiloAVenir
      .orEmpty()
      .map((e) => (e.id, e.dateDeDebut, AccueilEvenementsType.sessionMilo))
      .toList();

  final events = [
    ...animations,
    ...sessions,
  ].sorted((a, b) => a.$2.compareTo(b.$2)).take(3).map((e) => (e.$1, e.$3)).toList();

  return events.isNotEmpty ? AccueilEvenementsItem(events) : null;
}

AccueilItem? _alertesItem(AccueilSuccessState successState) {
  final alertes = successState.accueil.alertes;
  return alertes != null ? AccueilAlertesItem(alertes) : null;
}

AccueilItem? _orientationItem(AppState state) {
  return state.configurationState.getBrand().isCej ? AccueilOrientationItem() : null;
}

AccueilItem? _suiviDesOffresItem() {
  return AccueilSuiviDesOffresItem();
}

AccueilItem? _offreSuivies(Store<AppState> store) {
  final nonPostuledOffreIds = store.state.favoriListState.nonPostuledOffreIdsAfter(Duration(days: 3));
  final blacklistedOffreIds = store.state.offresSuiviesState.blackListedOffreIds;

  final offreFavorisIds = nonPostuledOffreIds.where((id) => !blacklistedOffreIds.contains(id)).toList();
  final offreSuiviesState = store.state.offresSuiviesState;
  final updateFavorisState = store.state.favoriUpdateState;

  if (offreSuiviesState.confirmationOffre != null) {
    return OffreSuivieAccueilItem(
      offreId: offreSuiviesState.confirmationOffre!.offreId,
    );
  }

  if (updateFavorisState.confirmationOffre != null) {
    return OffreSuivieAccueilItem(
      offreId: updateFavorisState.confirmationOffre!.offreId,
    );
  }

  if (offreSuiviesState.offresSuivies.isNotEmpty) {
    return OffreSuivieAccueilItem(
      offreId: offreSuiviesState.offresSuivies.first.offreDto.id,
    );
  }

  if (offreFavorisIds.isNotEmpty) {
    return OffreSuivieAccueilItem(offreId: offreFavorisIds.first);
  }

  return null;
}

AccueilItem? _errorDegradeeItem(AccueilSuccessState accueilState) {
  final accueilErreur = accueilState.accueil.accueilErreur;
  return accueilErreur != null ? ErrorDegradeeItem(accueilErreur) : null;
}

AccueilItem? _onboardingItem(AppState state) {
  final onboarding = state.onboardingState.onboarding;
  if (onboarding != null && onboarding.showOnboarding) {
    return OnboardingItem(
      completedSteps: onboarding.completedSteps(
        state.onboardingStepsVisibility(),
      ),
      totalSteps: onboarding.totalSteps(state.onboardingStepsVisibility()),
    );
  }
  return null;
}

List<RemoteCampagneAccueilItem> remoteCampagneAccueilItems(
  Store<AppState> store,
  AppState state,
) {
  final brand = state.configurationState.configuration?.brand;
  final accompagnement = state.user()?.accompagnement;

  return state.remoteCampagneAccueilState.campagnes
      .map((campagne) {
        if (campagne.brand != null && campagne.brand != brand) return null;
        if (!campagne.accompagnements.contains(accompagnement)) return null;
        if (!campagne.isActive) return null;
        return RemoteCampagneAccueilItem(
          title: campagne.title,
          cta: campagne.cta,
          url: campagne.url,
          onDismissed: () => store.dispatch(RemoteCampagneAccueilDismissAction(campagne.id)),
        );
      })
      .nonNulls
      .toList();
}

AccueilItem? _ratingAppItem(AppState state) {
  return state.ratingState is ShowRatingState ? RatingAppItem() : null;
}

AccueilItem? _campagneEvaluationItem(AppState state) {
  final campagne = state.campagneState.campagne;
  if (campagne != null) {
    return CampagneEvaluationItem(
      titre: campagne.titre,
      description: campagne.description,
    );
  }
  return null;
}

bool withNewInAppNotifications(Store<AppState> store) {
  final inAppNotificationsState = store.state.inAppNotificationsState;
  final dateDerniereConsultation = store.state.dateConsultationNotificationState.date;

  if (inAppNotificationsState is! InAppNotificationsSuccessState) {
    return false;
  }

  final notification = inAppNotificationsState.notifications.firstOrNull;

  if (notification == null) {
    return false;
  }

  final isNew = dateDerniereConsultation != null ? notification.date.isAfter(dateDerniereConsultation) : true;
  return isNew;
}

bool _shouldShowAllowNotifications(Store<AppState> store) {
  final onboarding = store.state.onboardingState.onboarding;
  if (onboarding != null) {
    return onboarding.showNotificationsOnboarding;
  }
  return false;
}
