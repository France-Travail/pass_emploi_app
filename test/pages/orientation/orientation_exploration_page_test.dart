import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_aucun_favori_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_card_stack.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_exploration_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_tile.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_widgets.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_resultat_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

import '../../doubles/orientation_fixtures.dart';
import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  late Store<AppState> store;
  late List<OrientationTrackingEvent> events;
  late List<Map<dynamic, dynamic>> accessibilityMessages;

  setUp(() {
    events = [];
    accessibilityMessages = [];
    OrientationTrackingEvent.onSend = events.add;
  });

  tearDown(() => OrientationTrackingEvent.onSend = null);

  void listenToAccessibility(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
      message,
    ) async {
      if (message is Map) accessibilityMessages.add(message);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(SystemChannels.accessibility, null),
    );
  }

  List<String> announcements() => [
    for (final message in accessibilityMessages)
      if (message["type"] == "announce") (message["data"] as Map)["message"] as String,
  ];

  int focusEvents() => accessibilityMessages.where((message) => message["type"] == "focus").length;

  Widget app(Widget home, {Brightness brightness = Brightness.light}) {
    return StoreProvider<AppState>(
      store: store,
      child: MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: home,
      ),
    );
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    OrientationExploration? exploration,
    int indexCourant = 0,
    bool realStore = false,
  }) async {
    final state = givenState().loggedInUser().withOrientationExploration(
      exploration ?? mockOrientationExploration(),
      indexCourant: indexCourant,
    );
    store = realStore ? Store<AppState>(reducer, initialState: state) : StoreSpy.withState(state);
    await tester.pumpWidget(app(OrientationExplorationPage(codesCentreInteret: ["27"]), brightness: brightness));
    await _laisserPasserLesDelaisA11y(tester);
  }

  Future<void> pumpPageOpenedFromHome(WidgetTester tester, {OrientationExploration? exploration}) async {
    final state = givenState().loggedInUser().withOrientationExploration(exploration ?? mockOrientationExploration());
    store = Store<AppState>(reducer, initialState: state);
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(OrientationExplorationPage.route(["27"])),
              child: const Text("accueil"),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text("accueil"));
    await tester.pumpAndSettle();
    await _laisserPasserLesDelaisA11y(tester);
  }

  void useScreen(WidgetTester tester, {required Size size, double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  List<OrientationExplorationDecisionAction> decisions() =>
      (store as StoreSpy).dispatchedActions.whereType<OrientationExplorationDecisionAction>().toList();

  testWidgets("demande les métiers des centres d'intérêt choisis à l'ouverture", (tester) async {
    await pumpPage(tester);

    final request = (store as StoreSpy).dispatchedActions.whereType<OrientationExplorationRequestAction>().single;
    expect(request.codesCentreInteret, ["27"]);
    expect(find.text("Métier 1 sur 3"), findsOneWidget);
  });

  group("décision", () {
    testWidgets("le bouton J'aime décide sur la carte courante et se trace comme un clic de bouton", (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(Strings.orientationJaime));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);

      expect(decisions().single.idProposition, "proposition-1");
      expect(decisions().single.decision, DecisionProposition.aime);
      expect(
        events,
        contains(
          OrientationTrackingEvent.decision(DecisionProposition.aime, OrientationDecisionSource.bouton, "D1102", 1),
        ),
      );
    });

    testWidgets("glisser la carte vers la gauche au-delà du seuil vaut Je passe, tracé comme un geste", (tester) async {
      await pumpPage(tester);

      await tester.drag(find.byType(OrientationMetierCard).last, const Offset(-400, 0));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);

      expect(decisions().single.decision, DecisionProposition.passe);
      expect(
        events,
        contains(
          OrientationTrackingEvent.decision(DecisionProposition.passe, OrientationDecisionSource.geste, "D1102", 1),
        ),
      );
    });

    testWidgets("un petit glissement ne décide rien et la carte revient", (tester) async {
      await pumpPage(tester);

      await tester.timedDrag(find.byType(OrientationMetierCard).last, const Offset(30, 0), const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);

      expect(decisions(), isEmpty);
    });

    testWidgets("la carte est tracée une fois affichée, une seule fois par carte", (tester) async {
      await pumpPage(tester, realStore: true);
      await tester.tap(find.text(Strings.orientationJaime));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);

      expect(
        events.where((event) => event.action == AnalyticsEventNames.orientationCarteAfficheeAction),
        [OrientationTrackingEvent.carteAffichee("D1102", 1), OrientationTrackingEvent.carteAffichee("D1102", 2)],
      );
    });

    testWidgets("quitter la page en cours d'exploration trace le numéro de la carte abandonnée", (tester) async {
      await pumpPage(tester, realStore: true, indexCourant: 1);

      await tester.pumpWidget(const SizedBox());

      expect(events.last, OrientationTrackingEvent.abandon("D1102", 2));
    });
  });

  group("fin de l'exploration", () {
    Future<void> decideLastCard(WidgetTester tester) async {
      await tester.tap(find.text(Strings.orientationJaime));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets("après la dernière carte, le chargement est annoncé tant que le résultat n'est pas là", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      await pumpPageOpenedFromHome(tester, exploration: mockOrientationExploration(nombrePropositions: 1));
      accessibilityMessages.clear();

      await decideLastCard(tester);

      expect(find.byType(OrientationExplorationPage), findsOneWidget);
      expect(find.byType(OrientationResultatPage), findsNothing);
      expect(find.bySemanticsLabel(Strings.orientationResultatLoadingA11y), findsOneWidget);
      expect(announcements(), contains(Strings.orientationResultatLoadingA11y));
      semantics.dispose();
    });

    testWidgets("avec 2 métiers retenus, la page des métiers retenus remplace l'exploration", (tester) async {
      await pumpPageOpenedFromHome(tester, exploration: mockOrientationExploration(nombrePropositions: 1));
      await decideLastCard(tester);

      store.dispatch(
        OrientationExplorationResultatAction([
          mockPropositionMetier(id: "proposition-1", ordre: 1),
          mockPropositionMetier(id: "proposition-2", ordre: 2, libelle: "Jardinier paysagiste / Jardinière paysagiste"),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OrientationExplorationPage), findsNothing);
      expect(find.byType(OrientationResultatPage), findsOneWidget);
      expect(find.text("Tes 2 métiers"), findsOneWidget);
      expect(find.byType(OrientationMetierTile), findsNWidgets(2));
    });

    testWidgets("avec aucun métier retenu, la page des favoris vides remplace l'exploration", (tester) async {
      await pumpPageOpenedFromHome(tester, exploration: mockOrientationExploration(nombrePropositions: 1));
      await decideLastCard(tester);

      store.dispatch(OrientationExplorationResultatAction([]));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(OrientationExplorationPage), findsNothing);
      expect(find.byType(OrientationResultatPage), findsNothing);
      expect(find.byType(OrientationAucunFavoriPage), findsOneWidget);
      expect(find.text("Aucun métier en favori pour l'instant"), findsOneWidget);

      await tester.tap(find.text(Strings.back));
      await tester.pumpAndSettle();

      expect(find.text("accueil"), findsOneWidget);
    });

    testWidgets("si le résultat n'arrive pas, l'échec est annoncé et réessayer renvoie la dernière décision", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      final actions = <dynamic>[];
      final state = givenState().loggedInUser().withOrientationExploration(
        mockOrientationExploration(nombrePropositions: 1),
        indexCourant: 1,
      );
      store = Store<AppState>(
        reducer,
        initialState: state,
        middleware: [
          (store, action, next) {
            actions.add(action);
            next(action);
          },
        ],
      );
      await tester.pumpWidget(app(OrientationExplorationPage(codesCentreInteret: ["27"])));
      await _laisserPasserLesDelaisA11y(tester);
      accessibilityMessages.clear();

      store.dispatch(OrientationExplorationResultatFailureAction());
      await tester.pump();
      await _laisserPasserLesDelaisA11y(tester);

      expect(announcements(), [Strings.miscellaneousErrorRetry]);

      await tester.tap(find.text(Strings.retry));
      await tester.pump();

      await _laisserPasserLesDelaisA11y(tester);

      expect(actions.whereType<OrientationExplorationResendAction>(), hasLength(1));
      expect(find.text(Strings.retry), findsNothing);
      expect(find.bySemanticsLabel(Strings.orientationResultatLoadingA11y), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("sans aucun métier, un message le dit et un retour est proposé", (tester) async {
      await pumpPageOpenedFromHome(tester, exploration: mockOrientationExploration(nombrePropositions: 0));

      expect(find.byType(OrientationExplorationPage), findsOneWidget);
      expect(find.text(Strings.orientationExplorationVide), findsOneWidget);

      await tester.tap(find.byWidgetPredicate((widget) => widget is DsfrButton && widget.label == Strings.back));
      await tester.pumpAndSettle();

      expect(find.byType(OrientationExplorationPage), findsNothing);
    });
  });

  group("lecteur d'écran", () {
    testWidgets("la carte du dessous n'est pas lue", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      expect(find.bySemanticsLabel("Boulanger / Boulangère"), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("la consigne de geste n'est pas lue", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);

      expect(find.bySemanticsLabel(Strings.orientationSwipeHint), findsNothing);
      semantics.dispose();
    });

    testWidgets("une décision annonce le métier décidé, le compteur et le métier suivant, sans déplacer le focus", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      await pumpPage(tester, realStore: true);
      accessibilityMessages.clear();

      await tester.tap(find.text(Strings.orientationJaime));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);

      expect(announcements(), ["Boulanger / Boulangère : j'aime. Métier 2 sur 3 : Boulanger / Boulangère"]);
      expect(focusEvents(), 0);
      semantics.dispose();
    });

    testWidgets("une décision prise depuis le détail, une fois celui-ci refermé, donne le focus à la nouvelle carte", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      listenToAccessibility(tester);
      useScreen(tester, size: const Size(390, 844));
      await pumpPage(tester, realStore: true);
      await tester.tap(find.byType(DsfrLink).first);
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);
      accessibilityMessages.clear();

      await tester.tap(find.text(Strings.orientationJaime));
      await tester.pumpAndSettle();
      await _laisserPasserLesDelaisA11y(tester);

      expect(focusEvents(), 1);
      expect(announcements(), isEmpty);
      expect((store.state.orientationExplorationState as OrientationExplorationSuccessState).indexCourant, 1);
      semantics.dispose();
    });

    testWidgets("le passage du chargement au contenu est annoncé", (tester) async {
      listenToAccessibility(tester);
      store = Store<AppState>(
        reducer,
        initialState: givenState().loggedInUser().copyWith(
          orientationExplorationState: OrientationExplorationLoadingState(),
        ),
      );
      await tester.pumpWidget(app(OrientationExplorationPage(codesCentreInteret: ["27"])));
      await _laisserPasserLesDelaisA11y(tester);

      store.dispatch(OrientationExplorationSuccessAction(mockOrientationExploration()));
      await tester.pump();
      await _laisserPasserLesDelaisA11y(tester);

      expect(announcements(), [Strings.orientationExplorationLoadedA11y]);
    });
  });

  group("échec du chargement", () {
    testWidgets("le passage à l'échec est annoncé et réessayer redemande les métiers", (tester) async {
      listenToAccessibility(tester);
      final actions = <dynamic>[];
      store = Store<AppState>(
        reducer,
        initialState: givenState().loggedInUser().copyWith(
          orientationExplorationState: OrientationExplorationLoadingState(),
        ),
        middleware: [
          (store, action, next) {
            actions.add(action);
            next(action);
          },
        ],
      );
      await tester.pumpWidget(app(OrientationExplorationPage(codesCentreInteret: ["27"])));
      await _laisserPasserLesDelaisA11y(tester);

      store.dispatch(OrientationExplorationFailureAction());
      await tester.pump();
      await _laisserPasserLesDelaisA11y(tester);

      expect(announcements(), [Strings.miscellaneousErrorRetry]);

      await tester.tap(find.text(Strings.retry));
      await tester.pump();

      expect(actions.whereType<OrientationExplorationRequestAction>(), hasLength(2));
    });
  });

  group("texte agrandi et petit écran", () {
    for (final brightness in Brightness.values) {
      testWidgets("pas de débordement à 200 % sur un écran de 320 dp, thème ${brightness.name}", (tester) async {
        useScreen(tester, size: const Size(320, 568), textScale: 2);

        await pumpPage(tester, brightness: brightness);

        expect(tester.takeException(), isNull);
        expect(find.text(Strings.orientationJaime), findsOneWidget);
      });
    }

    testWidgets("pas de débordement en paysage à 130 %", (tester) async {
      useScreen(tester, size: const Size(568, 320), textScale: 1.3);

      await pumpPage(tester, exploration: mockOrientationExploration(detaillee: true));

      expect(tester.takeException(), isNull);
    });

    testWidgets("à 200 %, la fiche d'un métier réel défile avec la page et ses boutons restent atteignables", (
      tester,
    ) async {
      useScreen(tester, size: const Size(320, 568), textScale: 2);
      await pumpPage(tester, exploration: mockOrientationExploration(detaillee: true));

      await tester.ensureVisible(find.text("Boulanger / Boulangère"));
      await tester.pump();
      expect(find.text("Boulanger / Boulangère").hitTestable(), findsOneWidget);

      await tester.ensureVisible(find.text(Strings.orientationJaime));
      await tester.pump();
      expect(find.text(Strings.orientationJaime).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets("en grand texte, plus de pile ni de consigne de geste : les boutons décident", (tester) async {
      useScreen(tester, size: const Size(320, 568), textScale: 1.3);
      await pumpPage(tester);

      expect(find.byType(OrientationCardStack), findsNothing);
      expect(find.text(Strings.orientationSwipeHint), findsNothing);

      await tester.ensureVisible(find.text(Strings.orientationJePasse));
      await tester.tap(find.text(Strings.orientationJePasse));
      await tester.pump();
      await _laisserPasserLesDelaisA11y(tester);

      expect(decisions().single.decision, DecisionProposition.passe);
      expect(
        events,
        contains(
          OrientationTrackingEvent.decision(DecisionProposition.passe, OrientationDecisionSource.bouton, "D1102", 1),
        ),
      );
    });
  });
}

// Le focus et les annonces du lecteur d'écran partent après un court délai.
Future<void> _laisserPasserLesDelaisA11y(WidgetTester tester) => tester.pump(const Duration(milliseconds: 200));
