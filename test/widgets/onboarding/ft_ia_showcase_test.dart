import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/ft_ia_tutorial/ft_ia_tutorial_actions.dart';
import 'package:pass_emploi_app/features/ft_ia_tutorial/ft_ia_tutorial_state.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/onboarding/ft_ia_showcase.dart';
import 'package:redux/redux.dart';

import '../../doubles/fixtures.dart';
import '../../dsl/app_state_dsl.dart';

/// Rappel de création (notification) : le formulaire est ouvert au-dessus de Mon suivi pendant son chargement. La mise
/// en avant « Crée tes démarches avec l'IA » ne doit pas être lancée sous le formulaire : son calque, invisible, captait
/// le premier toucher et fermait le tutoriel.
void main() {
  late List<dynamic> dispatchedActions;
  late Store<AppState> store;
  late GlobalKey<NavigatorState> navigatorKey;
  late int formTaps;

  /// Fait avancer le temps image par image : la mise en avant s'anime en boucle, pumpAndSettle ne rendrait pas la main.
  Future<void> pumpFor(WidgetTester tester, Duration duration) async {
    const step = Duration(milliseconds: 100);
    for (var elapsed = Duration.zero; elapsed < duration; elapsed += step) {
      await tester.pump(step);
    }
  }

  Future<void> pumpMonSuiviCoveredByForm(WidgetTester tester) async {
    dispatchedActions = [];
    formTaps = 0;
    navigatorKey = GlobalKey<NavigatorState>();
    store = Store<AppState>(
      reducer,
      initialState: givenState()
          .loggedInPoleEmploiUser()
          .monSuivi(monSuivi: mockMonSuivi(eligibleDemarchesIA: true))
          .copyWith(ftIaTutorialState: FtIaTutorialState(false)),
      middleware: [
        (store, action, next) {
          dispatchedActions.add(action);
          next(action);
        },
      ],
    );
    // Comme dans l'application, le ShowCaseWidget est dans la première page et le formulaire est poussé au-dessus. La
    // cible est en bas (bouton de Mon suivi) et la thématique en haut : le calque laisse passer les touchers sur la
    // zone de la cible.
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: FtIaShowcaseWrapper(
            child: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: FtIaShowcase(child: ElevatedButton(onPressed: () {}, child: const Text('Créer'))),
              ),
            ),
          ),
        ),
      ),
    );
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: ElevatedButton(onPressed: () => formTaps++, child: const Text('Thématique')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mon suivi a fini de charger : le tutoriel doit être montré.
    store.dispatch(FtIaTutorialSuccessAction(true));
    await tester.pump();
  }

  testWidgets('sous le formulaire, la mise en avant attend et le premier toucher sur le formulaire fonctionne', (
    tester,
  ) async {
    await pumpMonSuiviCoveredByForm(tester);
    // Le calque de mise en avant apparaît environ une seconde après son lancement.
    await pumpFor(tester, const Duration(seconds: 2));

    expect(find.text(Strings.iaFtShowcaseTitle), findsNothing);

    await tester.tap(find.text('Thématique'));
    await tester.pump();

    expect(formTaps, 1);
    expect(dispatchedActions.whereType<FtIaTutorialSeenAction>(), isEmpty);
  });

  testWidgets('au retour sur Mon suivi, la mise en avant est montrée une fois l’animation de retour terminée', (
    tester,
  ) async {
    await pumpMonSuiviCoveredByForm(tester);

    navigatorKey.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(Strings.iaFtShowcaseTitle), findsNothing, reason: 'Mon suivi revient encore au premier plan');

    // Fin de l'animation de retour, puis apparition de la bulle.
    await pumpFor(tester, const Duration(seconds: 2));

    expect(find.text(Strings.iaFtShowcaseTitle), findsOneWidget);
    expect(dispatchedActions.whereType<FtIaTutorialSeenAction>(), isEmpty);
  });
}
