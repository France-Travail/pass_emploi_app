import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/recherche/evenement_emploi/evenement_emploi_criteres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/evenement_emploi/evenement_emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/recherche_actions.dart';
import 'package:pass_emploi_app/models/alerte/evenement_emploi_alerte.dart';
import 'package:pass_emploi_app/models/recherche/recherche_request.dart';
import 'package:pass_emploi_app/pages/event_list_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_evenement_emploi_page.dart';
import 'package:pass_emploi_app/poc_evenements/pages/evenements_a_distance_page.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/presentation/events/event_tab_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/connectivity_widgets.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_tertiary_navigation.dart';
import 'package:redux/redux.dart';

class EventsTabPage extends StatefulWidget {
  final EventTab? initialTab;

  // POC « assistant IA » (mode démo) : les événements s'ouvrent depuis Solutions, par-dessus la page. La barre de
  // titre porte alors un retour.
  final bool avecRetour;

  EventsTabPage({this.initialTab, this.avecRetour = false});

  @override
  State<EventsTabPage> createState() => _EventsTabPageState();
}

class _EventsTabPageState extends State<EventsTabPage> {
  @override
  Widget build(BuildContext context) {
    return AutoFocusA11y(
      child: StoreConnector<AppState, EventsTabPageViewModel>(
        builder: (context, viewModel) => _Body(viewModel, widget.initialTab, avecRetour: widget.avecRetour),
        converter: (store) => EventsTabPageViewModel.create(store),
        onInit: _initializeRechercheEvenementEmploi,
      ),
    );
  }

  void _initializeRechercheEvenementEmploi(Store<AppState> store) {
    if (store.state.rechercheEvenementEmploiState.request != null) return;

    final recent = store.state.recherchesRecentesState.recentSearches;
    final EvenementEmploiAlerte? lastEventSearch = _lastEvenementEmploiSearch(recent);
    if (lastEventSearch == null) return;

    store.dispatch(
      RechercheRequestAction(
        RechercheRequest(
          EvenementEmploiCriteresRecherche(
            location: lastEventSearch.location,
            secteurActivite: lastEventSearch.secteurActivite,
          ),
          EvenementEmploiFiltresRecherche.noFiltre(),
          1,
        ),
      ),
    );
  }
}

EvenementEmploiAlerte? _lastEvenementEmploiSearch(List<Object?> recentSearches) {
  for (final s in recentSearches) {
    if (s is EvenementEmploiAlerte) return s;
  }
  return null;
}

class _Body extends StatelessWidget {
  final EventsTabPageViewModel viewModel;
  final EventTab? initialTab;
  final bool avecRetour;

  _Body(this.viewModel, this.initialTab, {required this.avecRetour});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      initialIndex: viewModel.tabs._index(initialTab),
      length: viewModel.tabs.length,
      child: Scaffold(
        backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
        appBar: avecRetour
            ? SecondaryAppBar(title: Strings.eventAppBarTitle)
            : PrimaryAppBar(title: Strings.eventAppBarTitle, withAutofocusA11y: true),
        body: ConnectivityContainer(
          child: viewModel.tabs.length == 1
              ? viewModel.tabs._pages()[0]
              : Column(
                  children: [
                    // POC événements : en démo Mission Locale, les 3 onglets tiennent sur une ligne en 14 px,
                    // même sur un téléphone de 360 dp de large.
                    DsfrTertiaryNavigation(
                      labels: viewModel.tabs._titles(ongletsPoc: viewModel.ongletsPoc),
                      compact: viewModel.tabs.length > 2,
                    ),
                    Expanded(
                      child: TabBarView(
                        children: viewModel.tabs._pages(),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

extension _Tabs on List<EventTab> {
  int _index(EventTab? tab) {
    if (tab == null) return 0;
    final index = indexOf(tab);
    return index == -1 ? 0 : index;
  }

  List<Widget> _pages() {
    return map((tab) {
      return switch (tab) {
        EventTab.maMissionLocale => EventListPage(),
        EventTab.rechercheExternes => RechercheEvenementEmploiPage(),
        EventTab.aDistance => const EvenementsADistancePage(),
      };
    }).toList();
  }

  List<String> _titles({required bool ongletsPoc}) {
    return map((tab) {
      return switch (tab) {
        EventTab.maMissionLocale => Strings.eventTabMaMissionLocale,
        EventTab.rechercheExternes => ongletsPoc ? PocEvenementsStrings.ongletPresDeMoi : Strings.eventTabExternes,
        EventTab.aDistance => PocEvenementsStrings.ongletADistance,
      };
    }).toList();
  }
}
