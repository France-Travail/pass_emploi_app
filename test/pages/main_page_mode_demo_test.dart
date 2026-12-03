import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/pages/main_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  group("Mode démo : la page principale sous le bandeau « Version démo conseiller »", () {
    // Un lien profond (assistant IA, rendez-vous, notification…) recrée la page principale avec une autre clé.
    Widget pagePrincipale(int lien, String contenu) => StoreProvider<AppState>(
      store: StoreSpy.withState(givenState().loggedInUser().withDemoMode()),
      child: MaterialApp(
        home: ModeDemoWrapper(key: ValueKey(lien), child: Text(contenu)),
      ),
    );

    testWidgets("un lien profond affiche le nouvel écran, pas l'ancien", (tester) async {
      await tester.pumpWidget(pagePrincipale(0, 'Accueil'));
      expect(find.text('Accueil'), findsOneWidget);

      await tester.pumpWidget(pagePrincipale(1, 'Assistant'));

      expect(find.text('Assistant'), findsOneWidget);
      expect(find.text('Accueil'), findsNothing);
    });

    testWidgets("le navigateur sous le bandeau est celui de la page principale affichée", (tester) async {
      await tester.pumpWidget(pagePrincipale(0, 'Accueil'));
      final premier = modeDemoNavigateur;

      await tester.pumpWidget(pagePrincipale(1, 'Assistant'));

      expect(premier, isNotNull);
      expect(modeDemoNavigateur, isNotNull);
      expect(modeDemoNavigateur, isNot(same(premier)));
      expect(
        find.descendant(of: find.byWidget(modeDemoNavigateur!.widget), matching: find.text('Assistant')),
        findsOneWidget,
      );
    });

    testWidgets("hors démo, pas de bandeau ni de navigateur à part", (tester) async {
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: StoreSpy.withState(givenState().loggedInUser()),
          child: const MaterialApp(home: ModeDemoWrapper(child: Text('Accueil'))),
        ),
      );

      expect(find.text('Accueil'), findsOneWidget);
      expect(modeDemoNavigateur, isNull);
    });
  });
}
