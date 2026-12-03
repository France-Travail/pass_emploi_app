import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/pages/actualite_mission_locale/actualite_mission_locale_page.dart';
import 'package:pass_emploi_app/pages/chat/chat_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_conversation.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_reglages_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/presentation/chat/chat_home_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_tertiary_navigation.dart';

enum ChatTab { conseiller, missionLocale, assistant }

class ChatHomePage extends StatelessWidget {
  final ChatTab? initialTab;

  const ChatHomePage({super.key, this.initialTab});

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, ChatHomePageViewModel>(
      converter: (store) => ChatHomePageViewModel.create(store),
      distinct: true,
      builder: (context, viewModel) {
        final tabs = viewModel.tabs;
        final missionLocaleIndex = tabs.indexOf(ChatHomePageTab.missionLocale);
        // POC « assistant IA » : l'onglet « Assistant » n'existe qu'en mode démo (-1 sinon).
        final assistantIndex = tabs.indexOf(ChatHomePageTab.assistant);
        return DefaultTabController(
          initialIndex: _tabIndex(initialTab, tabs),
          length: tabs.length,
          child: Scaffold(
            backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
            appBar: _ChatHomeAppBar(assistantIndex: assistantIndex),
            body: Builder(
              builder: (context) {
                if (tabs.length == 1) return tabs._pages()[0];
                return Column(
                  children: [
                    DsfrTertiaryNavigation(
                      labels: tabs._titles(),
                      badgeCountByTabIndex: missionLocaleIndex >= 0 && viewModel.unreadMissionLocaleCount > 0
                          ? <int, int>{missionLocaleIndex: viewModel.unreadMissionLocaleCount}
                          : const <int, int>{},
                      tagByTabIndex: assistantIndex >= 0
                          ? <int, String>{assistantIndex: PocAssistantTextes.badgeIa}
                          : const <int, String>{},
                      compact: tabs.length > 2,
                    ),
                    Expanded(
                      child: TabBarView(
                        children: tabs._pages(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// La barre de titre de Messages. Sur l'onglet « Assistant », une fois la présentation passée, elle donne accès aux
/// réglages de l'assistant.
class _ChatHomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChatHomeAppBar({required this.assistantIndex});

  final int assistantIndex;

  @override
  Size get preferredSize => const Size.fromHeight(PrimaryAppBar.toolBarHeight);

  @override
  Widget build(BuildContext context) {
    if (assistantIndex < 0) return PrimaryAppBar(title: Strings.menuChat, withAutofocusA11y: true);
    final controller = DefaultTabController.of(context);
    final assistant = PocAssistant.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, assistant]),
      builder: (context, _) => PrimaryAppBar(
        title: Strings.menuChat,
        withAutofocusA11y: true,
        actionButton: controller.index == assistantIndex && assistant.introVue
            ? pocAssistantBoutonReglages(context)
            : null,
      ),
    );
  }
}

int _tabIndex(ChatTab? tab, List<ChatHomePageTab> tabs) {
  if (tab == null) return 0;
  final index = tabs.indexOf(switch (tab) {
    ChatTab.conseiller => ChatHomePageTab.conseiller,
    ChatTab.missionLocale => ChatHomePageTab.missionLocale,
    ChatTab.assistant => ChatHomePageTab.assistant,
  });
  return index < 0 ? 0 : index;
}

extension _Tabs on List<ChatHomePageTab> {
  List<Widget> _pages() {
    return map((tab) {
      return switch (tab) {
        ChatHomePageTab.conseiller => ChatPage(withScaffold: false, withAppBar: false),
        ChatHomePageTab.missionLocale => ActualiteMissionLocalePage(),
        ChatHomePageTab.assistant => const PocAssistantOnglet(),
      };
    }).toList();
  }

  List<String> _titles() {
    return map((tab) {
      return switch (tab) {
        ChatHomePageTab.conseiller => Strings.chatTabMonConseiller,
        ChatHomePageTab.missionLocale => Strings.chatTabMaMissionLocale,
        ChatHomePageTab.assistant => PocAssistantTextes.onglet,
      };
    }).toList();
  }
}
