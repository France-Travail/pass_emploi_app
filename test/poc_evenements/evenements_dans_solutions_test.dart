import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_evenements/evenements_dans_solutions.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

import '../dsl/app_state_dsl.dart';

// Mode démo, maquettes Lumo du 11/12/2026 : le bloc « Événements WIP » en tête de Solutions.

void main() {
  Future<void> afficher(WidgetTester tester, AppState state, Widget widget) {
    final store = Store<AppState>((state, action) => state, initialState: state);
    return tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(home: Scaffold(body: widget)),
      ),
    );
  }

  testWidgets('en mode démo, le bloc montre « Événements », son tag « WIP » et sa phrase', (tester) async {
    await afficher(tester, givenState().loggedInPoleEmploiUser().withDemoMode(), const PocEvenementsBlocSolutions());

    expect(find.byType(PocEvenementsTuile), findsOneWidget);
    expect(find.text(PocEvenementsStrings.blocSolutionsTitre), findsOneWidget);
    expect(find.text(PocEvenementsStrings.blocSolutionsTag), findsOneWidget);
    expect(find.text(PocEvenementsStrings.blocSolutionsTexte), findsOneWidget);
  });

  testWidgets('hors mode démo, pas de bloc : les événements gardent leur onglet', (tester) async {
    await afficher(tester, givenState().loggedInPoleEmploiUser(), const PocEvenementsBlocSolutions());

    expect(find.byType(PocEvenementsTuile), findsNothing);
    expect(find.text(PocEvenementsStrings.blocSolutionsTitre), findsNothing);
  });

  testWidgets('la tuile se touche sur toute sa largeur', (tester) async {
    var touches = 0;
    await afficher(
      tester,
      givenState().loggedInPoleEmploiUser().withDemoMode(),
      PocEvenementsTuile(onTap: () => touches++),
    );

    await tester.tap(find.text(PocEvenementsStrings.blocSolutionsTexte));
    await tester.tap(find.text(PocEvenementsStrings.blocSolutionsTitre));

    expect(touches, 2);
  });

  testWidgets('A11y : un seul bouton, au nom lisible sans le sigle « WIP »', (tester) async {
    final poignee = tester.ensureSemantics();
    await afficher(
      tester,
      givenState().loggedInPoleEmploiUser().withDemoMode(),
      PocEvenementsTuile(onTap: () {}),
    );

    final bouton = find.bySemanticsLabel(PocEvenementsStrings.blocSolutionsA11y);
    expect(bouton, findsOneWidget);
    expect(
      tester.getSemantics(bouton),
      isSemantics(label: PocEvenementsStrings.blocSolutionsA11y, isButton: true, hasTapAction: true),
    );
    poignee.dispose();
  });
}
