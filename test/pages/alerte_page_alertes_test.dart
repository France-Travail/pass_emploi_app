import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/alerte/list/alerte_list_state.dart';
import 'package:pass_emploi_app/pages/alerte_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

import '../doubles/fixtures.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  testWidgets('A11y 7.1 : « N alertes » est un titre de niveau 2, chaque alerte un titre de niveau 3 (E12)', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = givenState().loggedIn().withSuggestionsRecherche().copyWith(
      alerteListState: AlerteListSuccessState([offreEmploiAlerte(), mockImmersionAlerteWithFiltres()]),
    );
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: state.spyStore(),
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('fr', 'FR')],
          home: Scaffold(body: AlertePage()),
        ),
      ),
    );

    expect(tester.getSemantics(find.bySemanticsLabel('2 alertes')).headingLevel, 2);

    for (final carte in ["Emploi, Maître-chien / Maîtresse-chien d'avalanche - Gironde", 'Immersion, title - Paris']) {
      final data = tester.getSemantics(find.bySemanticsLabel(carte)).getSemanticsData();
      expect(data.headingLevel, 3, reason: carte);
      // La carte reste un seul élément, bouton qui ouvre l'alerte ; sa corbeille reste un bouton à part.
      expect(data.flagsCollection.isButton, isTrue, reason: carte);
      expect(data.hasAction(SemanticsAction.tap), isTrue, reason: carte);
      expect(find.byTooltip('Supprimer l’alerte $carte'), findsOneWidget);
    }
    // Le type et l'intitulé ne sont pas restitués à part.
    for (final texte in ['Emploi', 'Immersion', 'title - Paris']) {
      expect(find.bySemanticsLabel(texte), findsNothing, reason: '« $texte » restitué à part');
    }
    semantics.dispose();
  });
}
