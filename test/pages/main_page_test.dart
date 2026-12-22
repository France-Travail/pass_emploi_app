import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/pages/accueil/accueil_page.dart';
import 'package:pass_emploi_app/pages/events_tab_page.dart';
import 'package:pass_emploi_app/pages/main_page.dart';
import 'package:pass_emploi_app/pages/mon_suivi_page.dart';
import 'package:pass_emploi_app/presentation/main_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_bottom_navigation.dart';
import 'package:pass_emploi_app/widgets/pass_emploi_material_app.dart';
import 'package:redux/redux.dart';

import '../dsl/app_state_dsl.dart';

void main() {
  testWidgets('la perte de l’agenda ferme le détail en cours et ramène à l’accueil', (tester) async {
    final store = await _open(tester, MainPageDisplayState.monSuivi);
    expect(find.byType(MonSuiviPage), findsOneWidget);
    final navigator = Navigator.of(tester.element(find.byType(MonSuiviPage)));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Détail'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await _changeProfile(tester, store, Accompagnement.ftEspaceCandidat);

    expect(navigator.canPop(), isFalse);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Détail'), findsNothing);
    expect(find.byType(AccueilPage), findsOneWidget);
    expect(_navigation(tester).currentIndex, 0);
    expect(_navigation(tester).items, hasLength(3));

    await _changeProfile(tester, store, Accompagnement.ftDemandeurDEmploi);
    expect(find.byType(AccueilPage), findsOneWidget);
    expect(_navigation(tester).items, hasLength(4));
  });

  testWidgets('la disparition de l’agenda ne transfère pas son nœud sémantique à Offres', (tester) async {
    final store = await _open(tester, MainPageDisplayState.monSuivi);
    int tabId(String label) => tester.getSemantics(find.bySemanticsLabel(RegExp('^$label, '))).id;
    final agenda = tabId('Agenda');
    final offres = tabId('Offres');

    await _changeProfile(tester, store, Accompagnement.ftEspaceCandidat);

    expect(tabId('Offres'), isNot(agenda));
    expect(tabId('Offres'), offres);
    await _changeProfile(tester, store, Accompagnement.ftDemandeurDEmploi);
    expect(tabId('Offres'), offres);
  });

  testWidgets('l’onglet Événements reste sélectionné quand l’agenda disparaît puis revient', (tester) async {
    final store = await _open(tester, MainPageDisplayState.evenements);
    expect(_navigation(tester).currentIndex, 3);

    await _changeProfile(tester, store, Accompagnement.ftEspaceCandidat);
    expect(_navigation(tester).currentIndex, 2);
    expect(find.byType(EventsTabPage), findsOneWidget);

    await _changeProfile(tester, store, Accompagnement.ftDemandeurDEmploi);
    expect(_navigation(tester).currentIndex, 3);
    expect(find.byType(EventsTabPage), findsOneWidget);
  });
}

DsfrBottomNavigation _navigation(WidgetTester tester) => tester.widget(find.byType(DsfrBottomNavigation));

Future<Store<AppState>> _open(WidgetTester tester, MainPageDisplayState tab) async {
  final state = givenState().loggedInUser(
    loginMode: LoginMode.POLE_EMPLOI,
    accompagnement: Accompagnement.ftDemandeurDEmploi,
  );
  final store = Store<AppState>(reducer, initialState: state);
  await tester.pumpWidget(
    StoreProvider<AppState>(
      store: store,
      child: PassEmploiMaterialApp(home: MainPage(displayState: tab)),
    ),
  );
  return store;
}

Future<void> _changeProfile(WidgetTester tester, Store<AppState> store, Accompagnement profile) async {
  final user = store.state.user()!;
  store.dispatch(UserProfileChangedAction(user, user.copyWith(accompagnement: profile)));
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
