import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_conversation.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/date_pickers/past_date_choice.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';
import 'package:redux/redux.dart';

import '../dsl/app_state_dsl.dart';

const _simulateur = 'demo-tache-204';
const _restos = 'demo-tache-207';

/// Le simulateur remplacé par une page vide : un test widget n'affiche pas de vraie page web.
class _FauxSimulateur extends StatelessWidget {
  const _FauxSimulateur();

  static const fermer = 'Fermer le faux simulateur';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(fermer)),
      ),
    );
  }
}

/// Un magasin qui retient ce qui lui est envoyé.
class _Magasin {
  _Magasin(AppState etat) {
    store = Store<AppState>(
      (state, dynamic action) => action is AppState ? action : state,
      initialState: etat,
      middleware: [
        (Store<AppState> store, dynamic action, NextDispatcher next) {
          if (action is! AppState) actions.add(action);
          next(action);
        },
      ],
    );
  }

  late final Store<AppState> store;
  final actions = <dynamic>[];
}

void main() {
  // Le plan, les offres et les événements du jeune fictif sont lus dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  final assistant = PocAssistant.instance;
  final demo = ModeDemoPlanAction.instance;
  final ouvrirLienDOrigine = PocAssistantConversation.ouvrirLien;
  final ouvrirSimulateurDOrigine = PocAidesJeunes.ouvrirSimulateur;
  final liensOuverts = <String>[];
  var simulateursOuverts = 0;

  // Le plan de la démo, lu une fois pour toutes : relu pendant un test widget, le fichier ne se chargerait pas.
  late ActionPlan plan;

  setUpAll(() async {
    demo.start(missionLocale: false);
    plan = ActionPlan.fromApiJson(await demo.planJson());
    await assistant.preparer();
  });

  setUp(() {
    demo.start(missionLocale: false);
    assistant
      ..delaiReponse = Duration.zero
      ..delaiSuite = Duration.zero
      ..demarrerDemo();
    liensOuverts.clear();
    simulateursOuverts = 0;
    PocAssistantConversation.ouvrirLien = (url) async {
      liensOuverts.add(url);
      return true;
    };
    PocAidesJeunes.ouvrirSimulateur = (context) {
      simulateursOuverts++;
      return Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const _FauxSimulateur()));
    };
  });

  tearDown(() {
    PocAssistantConversation.ouvrirLien = ouvrirLienDOrigine;
    PocAidesJeunes.ouvrirSimulateur = ouvrirSimulateurDOrigine;
  });

  PocAssistantContexte contexte() => PocAssistantContexte(plan: plan, prenom: 'Paul');

  List<PocAssistantMessageIa> reponses() => assistant.fil.whereType<PocAssistantMessageIa>().toList();

  List<String> services(PocAssistantMessageIa reponse) {
    return [for (final piece in reponse.pieces.whereType<PocAssistantPieceService>()) piece.service.id];
  }

  group('ce que répond l’assistant', () {
    test('les fins de mois : le simulateur d’aides d’abord, puis les Restos du cœur', () async {
      await assistant.demander(PocAssistantTextes.demandeFinDeMois, contexte());

      expect(reponses().last.texte, '${PocAssistantTextes.introFinDeMois} ${PocAssistantTextes.actionsDuPlan(2)}');
      expect(services(reponses().last), [_simulateur, _restos]);
    });

    test('le simulateur n’arrive jamais par un rappel, ni sur l’accueil ni en notification', () async {
      final finDeMois = PocAssistantTextes.nomCourt('FIN_DE_MOIS', 'Boucler mes fins de mois');
      final mots = <String?>[];
      final notifications = <String?>[];
      assistant.ouvrir(contexte());

      var jours = 0;
      while (jours < 10 && assistant.passerAuLendemain(contexte())) {
        jours++;
        mots.add(assistant.motAccueil);
        notifications.add(assistant.notification?.titre);
        assistant.ouvrir(contexte());
      }

      expect(jours, greaterThan(0));
      expect(mots, isNot(contains(PocAssistantTextes.ligneFil(finDeMois))));
      expect(notifications, isNot(contains(PocAssistantTextes.notificationFilTitre(finDeMois))));
      expect([for (final reponse in reponses()) ...services(reponse)], isNot(contains(_simulateur)));
    });
  });

  group('dans la conversation', () {
    Future<_Magasin> ouvrirLaConversation(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final magasin = _Magasin(
        givenState().loggedInPoleEmploiUser().withDemoMode().copyWith(actionPlanState: ActionPlanSuccessState(plan)),
      );
      assistant.accepterIntro();
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: magasin.store,
          child: MaterialApp(
            scaffoldMessengerKey: snackBarKey,
            home: const Scaffold(body: PocAssistantConversation()),
          ),
        ),
      );
      await tester.pump();
      return magasin;
    }

    Future<void> demanderPourLesFinsDeMois(WidgetTester tester) async {
      await tester.enterText(find.byType(EditableText), PocAssistantTextes.demandeFinDeMois);
      await tester.pump();
      await tester.tap(find.byTooltip(PocAssistantTextes.envoyer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump();
    }

    Future<void> toucherOuvrir(WidgetTester tester, {required int carte}) async {
      final ouvrir = find.text(PocAssistantTextes.ouvrir).at(carte);
      await tester.ensureVisible(ouvrir);
      await tester.pump();
      await tester.tap(ouvrir);
      await tester.pumpAndSettle();
    }

    Future<void> fermerLeSimulateur(WidgetTester tester) async {
      await tester.tap(find.text(_FauxSimulateur.fermer));
      await tester.pumpAndSettle();
    }

    /// Le jeune quitte l'app (par exemple pour « Faire la demande » sur le site de la CAF), puis y revient.
    Future<void> quitterLAppPuisRevenir(WidgetTester tester) async {
      for (final etape in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(etape);
      }
      await tester.pumpAndSettle();
    }

    testWidgets('« Ouvrir » ouvre le simulateur dans l’app ; en le refermant, « Tu as pu le faire ? »', (tester) async {
      await ouvrirLaConversation(tester);
      await demanderPourLesFinsDeMois(tester);

      await toucherOuvrir(tester, carte: 0);

      expect(simulateursOuverts, 1);
      expect(liensOuverts, isEmpty);
      expect(find.text(PocAssistantTextes.faitTitre), findsNothing);

      await fermerLeSimulateur(tester);

      expect(find.text(PocAssistantTextes.faitTitre), findsOneWidget);
      await tester.tap(find.text(PocAssistantTextes.faitPasEncore));
      await tester.pumpAndSettle();
      expect(find.text(PocAssistantTextes.reponsePasEncore), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('quitter l’app pendant la simulation ne pose pas la question : elle attend la fermeture', (
      tester,
    ) async {
      await ouvrirLaConversation(tester);
      await demanderPourLesFinsDeMois(tester);
      await toucherOuvrir(tester, carte: 0);

      await quitterLAppPuisRevenir(tester);

      expect(find.text(_FauxSimulateur.fermer), findsOneWidget);
      expect(find.text(PocAssistantTextes.faitTitre), findsNothing);

      await fermerLeSimulateur(tester);

      expect(find.text(PocAssistantTextes.faitTitre), findsOneWidget);
      await tester.tap(find.text(PocAssistantTextes.faitPasEncore));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('« Oui, c’est fait » ouvre la déclaration sur « Aujourd’hui », rien n’est enregistré sans elle', (
      tester,
    ) async {
      final magasin = await ouvrirLaConversation(tester);
      await demanderPourLesFinsDeMois(tester);
      await toucherOuvrir(tester, carte: 0);
      await fermerLeSimulateur(tester);

      await tester.tap(find.text(PocAssistantTextes.faitOui));
      await tester.pumpAndSettle();

      expect(tester.widget<PastDateChoice>(find.byType(PastDateChoice)).preselectToday, isTrue);
      expect(magasin.actions.whereType<ActionPlanDeclareAction>(), isEmpty);
      expect(magasin.actions.whereType<ActionPlanToggleDoneAction>(), isEmpty);
    });

    testWidgets('le lien des Restos du cœur part toujours dans le navigateur', (tester) async {
      await ouvrirLaConversation(tester);
      await demanderPourLesFinsDeMois(tester);

      await toucherOuvrir(tester, carte: 1);

      expect(simulateursOuverts, 0);
      expect(liensOuverts, [plan.findAction(_restos)!.url]);
    });
  });
}
