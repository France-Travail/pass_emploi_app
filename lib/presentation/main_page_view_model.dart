import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/features/actualite_mission_locale/actualite_mission_locale_state.dart';
import 'package:pass_emploi_app/features/chat/status/chat_status_state.dart';
import 'package:pass_emploi_app/features/date_consultation_actualite_mission_locale/date_consultation_actualite_mission_locale_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

// « lumo » : POC « assistant IA », l'onglet de Lumo n'existe qu'en mode démo.
enum MainTab { accueil, monSuivi, chat, solutions, evenements, lumo }

enum MainPageDisplayState {
  accueil,
  monSuivi,
  chat,
  evenements,
  evenementsRecherche,
  solutionsRecherche,
  solutionsOffresEnregistrees,
  solutionsAlertes,
  actualisationPoleEmploi,
  chatActualiteMissionLocale,
  // POC « assistant IA » (mode démo) : l'onglet « Lumo ».
  lumo,
}

class MainPageViewModel extends Equatable {
  final List<MainTab> tabs;
  final bool withChatBadge;

  /// POC « assistant IA » : en mode démo, la barre du bas devient Accueil, Agenda, Messages, Solutions, Lumo.
  final bool modeDemo;
  final Function resetDeeplink;
  final String actualisationPoleEmploiUrl;

  MainPageViewModel({
    required this.tabs,
    required this.withChatBadge,
    this.modeDemo = false,
    required this.resetDeeplink,
    required this.actualisationPoleEmploiUrl,
  });

  factory MainPageViewModel.create(Store<AppState> store) {
    final chatStatusState = store.state.chatStatusState;

    final hasUnreadChat = (chatStatusState is ChatStatusSuccessState) && (chatStatusState.hasUnreadMessages);
    final hasNewActualite = _hasNewActualite(
      store.state.actualiteMissionLocaleState,
      store.state.dateConsultationActualiteMissionLocaleState,
    );

    final modeDemo = store.state.demoState;
    return MainPageViewModel(
      tabs: modeDemo
          // Les événements quittent la barre : ils s'ouvrent depuis Solutions.
          ? [
              MainTab.accueil,
              if (store.state.hasMonSuivi()) MainTab.monSuivi,
              if (store.state.hasChat()) MainTab.chat,
              MainTab.solutions,
              MainTab.lumo,
            ]
          : [
              MainTab.accueil,
              if (store.state.hasMonSuivi()) MainTab.monSuivi,
              MainTab.solutions,
              MainTab.evenements,
              if (store.state.hasChat()) MainTab.chat,
            ],
      withChatBadge: store.state.hasChat() && (hasUnreadChat || hasNewActualite),
      modeDemo: modeDemo,
      resetDeeplink: () => store.dispatch(ResetDeeplinkAction()),
      actualisationPoleEmploiUrl: store.state.configurationState.configuration?.actualisationPoleEmploiUrl ?? "",
    );
  }

  @override
  List<Object?> get props => [tabs, withChatBadge, modeDemo];
}

bool _hasNewActualite(
  ActualiteMissionLocaleState actualiteMissionLocaleState,
  DateConsultationActualiteMissionLocaleState dateConsultationActualiteMissionLocaleState,
) {
  if (actualiteMissionLocaleState is! ActualiteMissionLocaleSuccessState) return false;
  final lastConsultation = dateConsultationActualiteMissionLocaleState.date;
  if (lastConsultation == null) return actualiteMissionLocaleState.result.isNotEmpty;
  return actualiteMissionLocaleState.result.any((actualite) => actualite.dateCreation.isAfter(lastConsultation));
}
