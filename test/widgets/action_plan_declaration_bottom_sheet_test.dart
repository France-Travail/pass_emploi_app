import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/action_plan_declaration_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';
import 'package:redux/redux.dart';

import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  const actionId = 'tache-1';

  ActionPlan plan({bool done = false}) => ActionPlan(
    id: 'plan',
    greeting: '',
    objectives: [
      ActionPlanObjective(
        id: 'objective',
        title: 'Trouver un emploi',
        theme: 'EMPLOI',
        actions: [
          ActionPlanAction(
            id: actionId,
            label: 'Je crée mon CV',
            kind: ActionPlanActionKind.advice,
            declarationRequise: true,
            done: done,
            categorie: 'Emploi',
          ),
        ],
      ),
    ],
  );

  Future<StoreSpy> pump(WidgetTester tester, AppState state) async {
    final store = StoreSpy.withState(state);
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: const MaterialApp(
          home: Scaffold(body: ActionPlanDeclarationBottomSheet(actionId: actionId)),
        ),
      ),
    );
    // AutoFocusA11y (titre) déclenche un Timer de 100 ms à l'ouverture.
    await tester.pump(const Duration(milliseconds: 150));
    return store;
  }

  AppState milo([ActionPlanDeclarationState? declaration]) => givenState().loggedInMiloUser().copyWith(
    actionPlanState: ActionPlanSuccessState(plan()),
    actionPlanDeclarationState: declaration ?? ActionPlanDeclarationNotInitializedState(),
  );

  AppState franceTravail() =>
      givenState().loggedInPoleEmploiUser().copyWith(actionPlanState: ActionPlanSuccessState(plan()));

  testWidgets('Mission Locale : tag, titre, date et description', (tester) async {
    await pump(tester, milo());

    expect(find.text('EMPLOI'), findsOneWidget);
    expect(find.text('Je crée mon CV'), findsOneWidget);
    expect(find.text(Strings.actionPlanDeclarationQuand), findsOneWidget);
    expect(find.text(Strings.actionPlanDeclarationDecrireObligatoire), findsOneWidget);
    expect(find.text(Strings.actionPlanDeclarationDecrireAide), findsOneWidget);
  });

  testWidgets('France Travail : pas de description', (tester) async {
    await pump(tester, franceTravail());

    expect(find.text(Strings.actionPlanDeclarationDecrireObligatoire), findsNothing);
  });

  testWidgets('France Travail : la date suffit pour déclarer', (tester) async {
    final store = await pump(tester, franceTravail());

    await tester.tap(find.text(Strings.dateSuggestionHier));
    await tester.pump();
    await tester.tap(find.text(Strings.markActionAsDone));
    await tester.pump();

    expect(store.dispatchedActions.whereType<ActionPlanDeclareAction>(), hasLength(1));
  });

  testWidgets('Mission Locale : pas de déclaration sans commentaire non vide', (tester) async {
    final store = await pump(tester, milo());

    await tester.tap(find.text(Strings.dateSuggestionHier));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '   ');
    await tester.pump();
    await tester.tap(find.text(Strings.markActionAsDone));
    await tester.pump();

    expect(store.dispatchedActions.whereType<ActionPlanDeclareAction>(), isEmpty);
  });

  testWidgets('pendant le chargement, le bouton ne déclare pas une seconde fois', (tester) async {
    final store = await pump(tester, milo(ActionPlanDeclarationLoadingState(actionId)));

    await tester.tap(find.text(Strings.dateSuggestionHier));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'Mon CV');
    await tester.pump();
    await tester.tap(find.text(Strings.markActionAsDone), warnIfMissed: false);
    await tester.pump();

    expect(store.dispatchedActions.whereType<ActionPlanDeclareAction>(), isEmpty);
  });

  testWidgets('pendant le chargement, la bottomsheet ne peut pas être fermée', (tester) async {
    await pump(tester, milo(ActionPlanDeclarationLoadingState(actionId)));

    expect(find.text(Strings.close), findsNothing);
    expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
  });

  testWidgets("hors chargement, la bottomsheet peut être fermée", (tester) async {
    await pump(tester, milo());

    expect(find.text(Strings.close), findsOneWidget);
    expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isTrue);
  });

  testWidgets('pendant le chargement, affiche un indicateur', (tester) async {
    await pump(tester, milo(ActionPlanDeclarationLoadingState(actionId)));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets("affiche le message d'échec", (tester) async {
    await pump(
      tester,
      milo(ActionPlanDeclarationFailureState(actionId, ActionPlanDeclarationFailureReason.solutionRetiree)),
    );

    expect(find.text(Strings.actionPlanDeclarationSolutionRetiree), findsOneWidget);
  });

  testWidgets('affiche le succès', (tester) async {
    await pump(tester, milo(ActionPlanDeclarationSuccessState(actionId)));

    expect(find.text(Strings.actionPlanDeclarationSuccesEnregistree), findsOneWidget);
    expect(find.text(Strings.actionPlanDeclarationVoirAgenda), findsOneWidget);
    expect(find.text(Strings.actionPlanDeclarationRetourPlan), findsOneWidget);
  });

  testWidgets('le bouton Marquer comme terminé est fixé en bas, hors du contenu défilant', (tester) async {
    await pump(tester, milo());

    expect(
      find.ancestor(of: find.text(Strings.markActionAsDone), matching: find.byType(SingleChildScrollView)),
      findsNothing,
    );
    expect(
      find.ancestor(of: find.text(Strings.actionPlanDeclarationQuand), matching: find.byType(SingleChildScrollView)),
      findsOneWidget,
    );
  });

  testWidgets("show réinitialise la déclaration avant d'ouvrir la bottomsheet", (tester) async {
    final store = StoreSpy.withState(
      milo(ActionPlanDeclarationFailureState(actionId, ActionPlanDeclarationFailureReason.autre)),
    );
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActionPlanDeclarationBottomSheet.show(context, actionId),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(store.dispatchedActions.whereType<ActionPlanDeclarationResetAction>(), hasLength(1));
    expect(find.byType(ActionPlanDeclarationBottomSheet), findsOneWidget);
  });

  Future<Store<AppState>> ouvrirDeclaration(WidgetTester tester) async {
    final initial = givenState()
        .loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftDemandeurDEmploi)
        .withActionPlanSuccess(plan());
    final store = Store<AppState>(reducer, initialState: initial);
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: const MaterialApp(home: Scaffold(body: Text('accueil'))),
      ),
    );
    ActionPlanDeclarationBottomSheet.show(tester.element(find.text('accueil')), actionId);
    await tester.pumpAndSettle();
    expect(find.text(Strings.markActionAsDone), findsOneWidget);

    return store;
  }

  testWidgets('la suppression de la tâche ferme la déclaration sans changement de profil', (tester) async {
    final store = await ouvrirDeclaration(tester);
    store.dispatch(ActionPlanEmptyAction());
    await tester.pumpAndSettle();
    expect(find.byType(ActionPlanDeclarationBottomSheet), findsNothing);
    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('une tâche terminée ailleurs ferme le formulaire de saisie', (tester) async {
    final store = await ouvrirDeclaration(tester);
    store.dispatch(ActionPlanSuccessAction(plan(done: true)));
    await tester.pumpAndSettle();
    expect(find.byType(ActionPlanDeclarationBottomSheet), findsNothing);
  });

  testWidgets('la confirmation reste ouverte quand le plan passe à terminé pendant l’envoi', (tester) async {
    final store = await ouvrirDeclaration(tester);
    store.dispatch(ActionPlanDeclarationLoadingAction(actionId));
    store.dispatch(ActionPlanSuccessAction(plan(done: true)));
    await tester.pump();
    store.dispatch(ActionPlanDeclarationSuccessAction(actionId));
    await tester.pumpAndSettle();
    expect(find.text(Strings.actionPlanDeclarationSuccesEnregistree), findsOneWidget);
  });

  testWidgets('un autre compte ne reprend ni le plan ni la déclaration en cours', (tester) async {
    final store = await ouvrirDeclaration(tester);
    store.dispatch(ActionPlanDeclarationLoadingAction(actionId));
    await tester.pump();
    store.dispatch(LoginSuccessAction(store.state.user()!.copyWith(id: 'autre')));
    await tester.pumpAndSettle();
    expect(store.state.actionPlanState, isA<ActionPlanNotInitializedState>());
    expect(store.state.actionPlanDeclarationState, isA<ActionPlanDeclarationNotInitializedState>());
    expect(find.byType(ActionPlanDeclarationBottomSheet), findsNothing);
    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('la déclaration ouverte se ferme si le jeune passe en espace candidat', (tester) async {
    final store = await ouvrirDeclaration(tester);
    final user = store.state.user()!;
    store.dispatch(UserProfileChangedAction(user, user.copyWith(accompagnement: Accompagnement.ftEspaceCandidat)));
    await tester.pumpAndSettle();

    expect(find.byType(ActionPlanDeclarationBottomSheet), findsNothing);
    expect(find.text('accueil'), findsOneWidget);
  });

  group("annonces pour lecteur d'écran", () {
    Future<List<String>> pumpEtCapteAnnonces(WidgetTester tester, AppState initial, List<AppState> transitions) async {
      final annonces = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (message) async {
        final map = message as Map;
        if (map['type'] == 'announce') annonces.add((map['data'] as Map)['message'] as String);
        return null;
      });
      addTearDown(() => messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, null));
      final store = Store<AppState>((state, action) => action is AppState ? action : state, initialState: initial);
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: const MaterialApp(
            home: Scaffold(body: ActionPlanDeclarationBottomSheet(actionId: actionId)),
          ),
        ),
      );
      for (final transition in transitions) {
        store.dispatch(transition);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      }
      return annonces;
    }

    testWidgets("annonce le message d'échec", (tester) async {
      final annonces = await pumpEtCapteAnnonces(tester, milo(), [
        milo(ActionPlanDeclarationLoadingState(actionId)),
        milo(ActionPlanDeclarationFailureState(actionId, ActionPlanDeclarationFailureReason.solutionRetiree)),
      ]);

      expect(annonces, [Strings.actionPlanDeclarationSolutionRetiree]);
    });

    testWidgets('annonce la confirmation au succès', (tester) async {
      final annonces = await pumpEtCapteAnnonces(tester, milo(), [
        milo(ActionPlanDeclarationLoadingState(actionId)),
        milo(ActionPlanDeclarationSuccessState(actionId)),
      ]);

      final prenom = milo().user()!.firstName;
      // A11y 1.1 : l'emoji « 🎉 » du titre n'est pas annoncé.
      expect(annonces, [
        '${Strings.userActionConfirmationTitle(prenom).removeEmojisForScreenReaders()} '
            '${Strings.actionPlanDeclarationSuccesEnregistree}',
      ]);
    });
  });
}
