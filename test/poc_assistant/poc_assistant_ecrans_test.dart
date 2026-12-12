import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_accueil.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_cartes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_conversation.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_marque.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_reglages_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_saisie.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/date_pickers/past_date_choice.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';
import 'package:redux/redux.dart';

import '../dsl/app_state_dsl.dart';

/// Un magasin qui retient ce qui lui est envoyé. Lui envoyer un [AppState] remplace l'état : le test joue ainsi le
/// rôle de l'app quand elle enregistre une action.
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

  List<HandleDeepLinkAction> get liens => actions.whereType<HandleDeepLinkAction>().toList();
}

class _FausseDictee implements PocAssistantDictee {
  _FausseDictee({this.disponible = true});

  final bool disponible;
  void Function(String texte)? surTexte;
  bool arretee = false;

  @override
  Future<bool> demarrer({required void Function(String texte) surTexte, required VoidCallback surFin}) async {
    this.surTexte = surTexte;
    return disponible;
  }

  @override
  Future<void> arreter() async => arretee = true;
}

void main() {
  // Le plan, les offres et les événements du jeune fictif sont lus dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  const permis = 'demo-tache-178';
  const lienPermis = 'https://mes-aides.francetravail.fr/mobilite/financer-vos-permis';
  // Le jeune des tests s'appelle « F ».
  const prenom = 'F';

  final assistant = PocAssistant.instance;
  final demo = ModeDemoPlanAction.instance;
  final ouvrirLienDOrigine = PocAssistantConversation.ouvrirLien;
  final dicteeDOrigine = PocAssistantDictee.fabrique;
  final delaiArriveeDOrigine = PocAssistantNotificationHote.delaiArrivee;
  final dureeAffichageDOrigine = PocAssistantNotificationHote.dureeAffichage;
  final liensOuverts = <String>[];

  /// Le plan de la démo à l'arrivée, puis le même une fois « Je me renseigne sur les aides au permis » déclarée.
  late ActionPlan plan;
  late ActionPlan planPermisCommence;

  setUpAll(() async {
    demo.start(missionLocale: false);
    plan = ActionPlan.fromApiJson(await demo.planJson());
    await demo.respond(
      RequestOptions(
        method: 'PATCH',
        baseUrl: 'https://api.test',
        path: '/jeunes/SEVP/plan-action/taches/$permis',
        data: {'terminee': true},
      ),
    );
    planPermisCommence = ActionPlan.fromApiJson(await demo.planJson());
    await assistant.preparer();
  });

  setUp(() {
    demo.start(missionLocale: false);
    assistant
      ..delaiReponse = Duration.zero
      ..delaiSuite = Duration.zero
      ..demarrerDemo();
    liensOuverts.clear();
    PocAssistantConversation.ouvrirLien = (url) async {
      liensOuverts.add(url);
      return true;
    };
    PocAssistantNotificationHote.delaiArrivee = const Duration(milliseconds: 20);
    PocAssistantNotificationHote.dureeAffichage = const Duration(seconds: 2);
  });

  tearDown(() {
    PocAssistantConversation.ouvrirLien = ouvrirLienDOrigine;
    PocAssistantDictee.fabrique = dicteeDOrigine;
    PocAssistantNotificationHote.delaiArrivee = delaiArriveeDOrigine;
    PocAssistantNotificationHote.dureeAffichage = dureeAffichageDOrigine;
  });

  AppState etat({bool modeDemo = true, bool missionLocale = false, ActionPlan? avecPlan, bool sansPlan = false}) {
    final connecte = missionLocale ? givenState().loggedInMiloUser() : givenState().loggedInPoleEmploiUser();
    final state = modeDemo ? connecte.withDemoMode() : connecte;
    return sansPlan ? state : state.copyWith(actionPlanState: ActionPlanSuccessState(avecPlan ?? plan));
  }

  PocAssistantContexte contexte() => PocAssistantContexte(plan: plan, prenom: prenom);

  /// Un écran de téléphone (390 × 844).
  Future<void> afficher(WidgetTester tester, _Magasin magasin, Widget ecran, {bool pleinePage = false}) {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      StoreProvider<AppState>(
        store: magasin.store,
        child: MaterialApp(
          scaffoldMessengerKey: snackBarKey,
          home: pleinePage ? ecran : Scaffold(body: ecran),
        ),
      ),
    );
  }

  /// Les annonces au lecteur d'écran et la prise de focus des titres partent avec un léger retard.
  Future<void> laisserFinir(WidgetTester tester) => tester.pump(const Duration(seconds: 1));

  Future<void> ouvrirLaConversation(WidgetTester tester, _Magasin magasin) async {
    assistant.accepterIntro();
    await afficher(tester, magasin, const PocAssistantConversation());
    await tester.pump();
  }

  Future<void> attendreLaReponse(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
  }

  Future<void> demander(WidgetTester tester, String demande) async {
    await tester.enterText(find.byType(EditableText), demande);
    await tester.pump();
    await tester.tap(find.byTooltip(PocAssistantTextes.envoyer));
    await tester.pump();
    await attendreLaReponse(tester);
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pump();
    await tester.tap(cible);
    await tester.pump();
  }

  /// Le plan de la démo, relu pendant un test. Le fichier propre à la marque n'existe pas, et le lecteur de fichiers
  /// garde cet échec en mémoire : gardé d'un test précédent, il ne se relirait pas dans celui-ci.
  Future<ActionPlan> planDeLaDemo(WidgetTester tester) async {
    rootBundle.evict('assets/mode_demo/cej/plan_action.json');
    final json = await tester.runAsync(demo.planJson);
    return ActionPlan.fromApiJson(json!);
  }

  /// Le jeune ouvre le site de la première action proposée, puis revient dans l'app.
  Future<void> ouvrirLeSitePuisRevenir(WidgetTester tester) async {
    await toucher(tester, find.text(PocAssistantTextes.ouvrir).first);
    // Le navigateur passe devant l'app, puis le jeune revient : les états se suivent comme sur un téléphone.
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

  group('la conversation, dans Messages', () {
    testWidgets('la présentation passe d’abord, puis l’assistant dit bonjour', (tester) async {
      await afficher(tester, _Magasin(etat()), const PocAssistantOnglet());

      expect(find.text(PocAssistantTextes.introTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.introErreur), findsOneWidget);
      expect(find.text(PocAssistantTextes.bonjour(prenom)), findsNothing);

      await tester.tap(find.text(PocAssistantTextes.introCestParti));
      await tester.pump();
      await tester.pump();

      expect(find.text(PocAssistantTextes.introTitre), findsNothing);
      expect(find.text(PocAssistantTextes.bonjour(prenom)), findsOneWidget);
      expect(find.text(PocAssistantTextes.ideesPlan), findsOneWidget);
      expect(find.text(PocAssistantTextes.demandePermis), findsOneWidget);
      expect(find.text(PocAssistantTextes.demandeBilan), findsOneWidget);
    });

    testWidgets('une demande écrite reçoit deux actions du plan', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await tester.enterText(find.byType(EditableText), 'Comment payer mon permis ?');
      await tester.pump();
      await tester.tap(find.byTooltip(PocAssistantTextes.envoyer));
      await tester.pump();

      expect(find.text('Comment payer mon permis ?'), findsOneWidget);
      expect(find.text(PocAssistantTextes.recherche), findsOneWidget);
      expect(find.text(PocAssistantTextes.demandePermis), findsNothing);

      await attendreLaReponse(tester);

      expect(find.text(PocAssistantTextes.recherche), findsNothing);
      expect(
        find.text('${PocAssistantTextes.introPermis} ${PocAssistantTextes.actionsDuPlan(2)}'),
        findsOneWidget,
      );
      expect(find.text('Je me renseigne sur les aides au permis'), findsOneWidget);
      expect(find.text('Je me renseigne sur le permis à 1 euro'), findsOneWidget);
      expect(find.text(PocAssistantTextes.ouvrir), findsNWidgets(2));
      expect(find.text(PocAssistantTextes.dansTonPlan.toUpperCase()), findsNWidgets(2));
    });

    testWidgets('une idée proposée se touche au lieu de s’écrire', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.text(PocAssistantTextes.demandeBilan));
      await attendreLaReponse(tester);

      expect(find.text(PocAssistantTextes.bilan(3, 25)), findsOneWidget);
      expect(find.text(PocAssistantTextes.queFaireEnsuite), findsOneWidget);
      // Une ligne par objectif du plan, avec son avancement.
      expect(find.text(Strings.inviteAccueilProgressBadge(0, 6)), findsOneWidget);
    });

    testWidgets('au retour d’un site, « Tu as pu le faire ? » ; « Pas encore » propose un rappel', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);

      await ouvrirLeSitePuisRevenir(tester);

      expect(liensOuverts, [lienPermis]);
      expect(find.text(PocAssistantTextes.faitTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.faitExplication), findsOneWidget);

      await tester.tap(find.text(PocAssistantTextes.faitPasEncore));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.faitTitre), findsNothing);
      expect(find.text(PocAssistantTextes.reponsePasEncore), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelDemain), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelWeekEnd), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelNon), findsOneWidget);
      expect(assistant.actionOuverte, isNull);
      await laisserFinir(tester);
    });

    testWidgets('sans avoir quitté l’app, la question n’est pas posée', (tester) async {
      PocAssistantConversation.ouvrirLien = (url) async => false;
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);

      await toucher(tester, find.text(PocAssistantTextes.ouvrir).first);
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.faitTitre), findsNothing);
      expect(assistant.actionOuverte, isNull);
    });

    testWidgets('« Ce n’est pas pour moi » retire l’action du plan, « Annuler » la remet', (tester) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);
      await demander(tester, PocAssistantTextes.demandePermis);
      await ouvrirLeSitePuisRevenir(tester);

      await tester.tap(find.text(PocAssistantTextes.faitPasPourMoi));
      await tester.pumpAndSettle();

      expect(magasin.actions.whereType<ActionPlanDeleteAction>().single.actionId, permis);
      expect(find.text(PocAssistantTextes.actionRetiree), findsOneWidget);
      expect(find.text(PocAssistantTextes.reponsePasPourMoi), findsOneWidget);
      expect(find.text(PocAssistantTextes.raisonPasConcerne), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.annuler));

      expect(find.text(PocAssistantTextes.actionRetiree), findsNothing);
      expect(find.text(PocAssistantTextes.actionRemise), findsOneWidget);
      expect(find.text(PocAssistantTextes.reponseRetraitAnnule), findsOneWidget);
      // Le plan est relu pour que l'accueil retrouve l'action.
      expect(magasin.actions.whereType<OnboardingQuestionnaireRequestAction>(), hasLength(1));
      await laisserFinir(tester);
    });

    testWidgets('« Oui, c’est fait » : la déclaration s’ouvre sur « Aujourd’hui », puis bravo et la suite', (
      tester,
    ) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);
      await demander(tester, PocAssistantTextes.demandePermis);
      await ouvrirLeSitePuisRevenir(tester);

      await tester.tap(find.text(PocAssistantTextes.faitOui));
      await tester.pumpAndSettle();

      expect(tester.widget<PastDateChoice>(find.byType(PastDateChoice)).preselectToday, isTrue);
      // Rien n'est enregistré sans la confirmation du jeune.
      expect(magasin.actions.whereType<ActionPlanDeclareAction>(), isEmpty);

      // La date est déjà choisie : le bouton enregistre tout de suite.
      await tester.tap(find.text(Strings.markActionAsDone));
      await tester.pump();

      final declaration = magasin.actions.whereType<ActionPlanDeclareAction>().single;
      expect(declaration.actionId, permis);
      expect(DateUtils.isSameDay(declaration.date, DateTime.now()), isTrue);

      // L'app enregistre l'action : le plan revient avec l'action faite.
      magasin.store.dispatch(
        etat(avecPlan: planPermisCommence).copyWith(
          actionPlanDeclarationState: ActionPlanDeclarationSuccessState(permis),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(PocAssistantTextes.retourConversation));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.actionEnregistree), findsOneWidget);
      expect(
        find.text(PocAssistantTextes.bravoSuite(prenom, 'ton permis', PocAssistantTextes.suite['demo-tache-179']!)),
        findsOneWidget,
      );
      expect(find.text(Strings.inviteAccueilProgressBadge(1, 6)), findsOneWidget);
      expect(find.text('Je recherche une auto-école proche de mon domicile'), findsOneWidget);
      expect(find.text(PocAssistantTextes.fait.toUpperCase()), findsOneWidget);
      expect(find.text(PocAssistantTextes.plusTard), findsOneWidget);
      expect(assistant.actionOuverte, isNull);
      await laisserFinir(tester);
    });

    testWidgets('la déclaration refermée sans enregistrer : la conversation reprend où elle en était', (tester) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);
      await demander(tester, PocAssistantTextes.demandePermis);
      await ouvrirLeSitePuisRevenir(tester);
      await tester.tap(find.text(PocAssistantTextes.faitOui));
      await tester.pumpAndSettle();

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.actionEnregistree), findsNothing);
      expect(find.text(PocAssistantTextes.ouvrir), findsNWidgets(2));
      expect(assistant.actionOuverte, isNull);
      await laisserFinir(tester);
    });

    testWidgets('une action absente du plan peut y être ajoutée', (tester) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);

      await demander(tester, 'Et le service militaire volontaire ?');

      expect(find.text(PocAssistantTextes.smv), findsOneWidget);
      expect(find.text('Je me renseigne sur le Service Militaire Volontaire'), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      expect(find.text(PocAssistantTextes.actionAjoutee), findsOneWidget);
      expect(find.text(PocAssistantTextes.reponseAjout), findsOneWidget);
      expect(magasin.actions.whereType<OnboardingQuestionnaireRequestAction>(), hasLength(1));
      expect(assistant.motAccueil, PocAssistantTextes.ligneAjoute);
      // Le plan de la démo a un objectif de plus, avec cette action.
      final planApres = await planDeLaDemo(tester);
      expect(planApres.findAction(pocAssistantSmvId), isNotNull);
      expect(planApres.objectives.length, plan.objectives.length + 1);
    });

    testWidgets('l’action ajoutée passe à « Dans ton plan » sans attendre ; retirée plus tard, elle se rajoute', (
      tester,
    ) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);
      await demander(tester, 'Et le service militaire volontaire ?');

      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      // Le plan n'est pas encore relu : la carte le dit déjà, et ne propose plus l'ajout.
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNothing);
      expect(find.text(PocAssistantTextes.dansTonPlan.toUpperCase()), findsOneWidget);
      expect(find.text(PocAssistantTextes.actionAjoutee), findsOneWidget);

      // Le plan relu arrive, avec l'action.
      magasin.store.dispatch(etat(avecPlan: await planDeLaDemo(tester)));
      await tester.pump();
      await tester.pump();

      expect(find.text(PocAssistantTextes.dansTonPlan.toUpperCase()), findsOneWidget);

      // Le jeune la supprime depuis l'accueil : la carte propose de nouveau de l'ajouter.
      magasin.store.dispatch(etat());
      await tester.pump();
      await tester.pump();

      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsOneWidget);
      expect(find.text(PocAssistantTextes.dansTonPlan.toUpperCase()), findsNothing);

      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      expect(find.text(PocAssistantTextes.actionAjoutee), findsNWidgets(2));
      expect(magasin.actions.whereType<OnboardingQuestionnaireRequestAction>(), hasLength(2));
    });

    testWidgets('chercher un emploi : deux offres, puis un objectif proposé qui rejoint le plan', (tester) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);

      await demander(tester, 'Je cherche un boulot');

      expect(find.text(PocAssistantTextes.offres), findsOneWidget);
      expect(find.byType(PocAssistantCarteOffre), findsNWidgets(2));
      expect(find.textContaining(PocAssistantTextes.voirToutesLesOffres), findsOneWidget);
      expect(find.text(PocAssistantTextes.objectifAbsent('Trouver un emploi')), findsOneWidget);
      expect(find.text(PocAssistantTextes.autresSuggestions(3)), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      expect(find.text(PocAssistantTextes.objectifAjoute), findsOneWidget);
      expect(find.text(PocAssistantTextes.reponseObjectifAjoute), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNothing);
      expect(find.text(PocAssistantTextes.dansTonPlan.toUpperCase()), findsOneWidget);
      expect(assistant.estNouveau(pocAssistantObjectifEmploiId), isTrue);
      expect(magasin.actions.whereType<OnboardingQuestionnaireRequestAction>(), hasLength(1));
      expect((await planDeLaDemo(tester)).findObjective(pocAssistantObjectifEmploiId)?.totalCount, 6);
    });

    testWidgets('l’objectif proposé peut être refusé', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, 'Je cherche un boulot');

      await toucher(tester, find.text(PocAssistantTextes.nonMerci));

      expect(find.text(PocAssistantTextes.reponseObjectifRefuse), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNothing);
      expect(assistant.estNouveau(pocAssistantObjectifEmploiId), isFalse);
    });

    testWidgets('des mots de détresse : les numéros d’aide s’affichent tout de suite', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await tester.enterText(find.byType(EditableText), "J'en peux plus");
      await tester.pump();
      await tester.tap(find.byTooltip(PocAssistantTextes.envoyer));
      await tester.pump();

      // Pas de « Je cherche… » : le message est fixe.
      expect(find.text(PocAssistantTextes.recherche), findsNothing);
      expect(find.text(PocAssistantTextes.securiteTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.securiteTexte), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.securiteAppeler3114));

      expect(liensOuverts, ['tel:3114']);
    });

    testWidgets('une panne garde le message, « Réessayer » le renvoie', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      assistant.simulerPanne(true);

      await demander(tester, PocAssistantTextes.demandePermis);

      expect(find.text(PocAssistantTextes.nonEnvoye), findsOneWidget);
      expect(find.text(PocAssistantTextes.panneTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.ouvrir), findsNothing);

      await toucher(tester, find.text(PocAssistantTextes.reessayer));
      await attendreLaReponse(tester);

      expect(find.text(PocAssistantTextes.nonEnvoye), findsNothing);
      expect(find.text(PocAssistantTextes.panneTitre), findsNothing);
      expect(find.text(PocAssistantTextes.demandePermis), findsOneWidget);
      expect(find.text(PocAssistantTextes.ouvrir), findsNWidgets(2));
    });

    testWidgets('un pouce dit si la réponse aide', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);
      final reponse = assistant.fil.whereType<PocAssistantMessageIa>().last;

      // Le bonjour ne se note pas : un seul couple de pouces, sous la réponse qui propose des actions.
      await toucher(tester, find.byTooltip(PocAssistantTextes.pouceOui));

      expect(assistant.avis(reponse.id), isTrue);

      await toucher(tester, find.byTooltip(PocAssistantTextes.pouceNon));

      expect(assistant.avis(reponse.id), isFalse);
      await laisserFinir(tester);
    });

    testWidgets('la demande peut être dictée', (tester) async {
      final dictee = _FausseDictee();
      PocAssistantDictee.fabrique = () => dictee;
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await tester.tap(find.byTooltip(PocAssistantTextes.dicter));
      await tester.pump();

      expect(find.text(PocAssistantTextes.saisieEcoute), findsOneWidget);

      dictee.surTexte!('je cherche un stage');
      await tester.pump();

      expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'je cherche un stage');

      await tester.tap(find.byTooltip(PocAssistantTextes.arreterDictee));
      await tester.pump();

      expect(dictee.arretee, isTrue);
      expect(find.text(PocAssistantTextes.saisieLabel), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('sans dictée sur le téléphone, un message le dit', (tester) async {
      PocAssistantDictee.fabrique = () => _FausseDictee(disponible: false);
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await tester.tap(find.byTooltip(PocAssistantTextes.dicter));
      await tester.pump();

      expect(find.text(PocAssistantTextes.dicteeIndisponible), findsOneWidget);
      expect(find.text(PocAssistantTextes.saisieLabel), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('le lendemain, l’assistant relance sur un objectif pas commencé', (tester) async {
      assistant.ouvrir(contexte());
      expect(assistant.passerAuLendemain(contexte()), isTrue);

      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(find.text(PocAssistantTextes.hier), findsOneWidget);
      expect(find.text(PocAssistantTextes.aujourdhui), findsOneWidget);
      expect(find.text(PocAssistantTextes.pasMaintenant), findsOneWidget);
      expect(find.text(PocAssistantTextes.plusDActualite), findsOneWidget);
      // Les idées de la veille ont laissé la place à la relance, et l'accueil n'a plus rien à signaler.
      expect(find.text(PocAssistantTextes.demandePermis), findsNothing);
      expect(assistant.motAccueil, isNull);
      expect(assistant.notification, isNull);
    });

    testWidgets('la conversation effacée, l’assistant redit bonjour', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, 'Merci');
      expect(find.text(PocAssistantTextes.merci), findsOneWidget);

      assistant.effacer();
      await tester.pump();
      await tester.pump();

      expect(find.text(PocAssistantTextes.merci), findsNothing);
      expect(find.text(PocAssistantTextes.bonjour(prenom)), findsOneWidget);
      expect(find.text(PocAssistantTextes.ideesPlan), findsOneWidget);
    });
  });

  group('l’onglet Lumo', () {
    testWidgets('l’en-tête « Lumo » et son tag IA, puis les réglages une fois la présentation passée', (tester) async {
      await afficher(tester, _Magasin(etat()), const PocLumoPage(), pleinePage: true);
      await tester.pump();

      expect(tester.getSize(find.byType(PocLumoEnTete)).height, 56);
      expect(find.text(PocAssistantTextes.lumo), findsOneWidget);
      // Le tag de l'en-tête, et le badge de la présentation.
      expect(find.text(PocAssistantTextes.badgeIa), findsNWidgets(2));
      expect(find.text(PocAssistantTextes.introTitre), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.reglagesA11y), findsNothing);

      await tester.tap(find.text(PocAssistantTextes.introCestParti));
      await tester.pump();
      await tester.pump();

      expect(find.text(PocAssistantTextes.bonjour(prenom)), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.reglagesA11y), findsOneWidget);

      await tester.tap(find.byTooltip(PocAssistantTextes.reglagesA11y));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.reglagesTitre), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('A11y : l’en-tête est le titre de la page, lu avec son tag « Lumo IA »', (tester) async {
      final semantics = tester.ensureSemantics();
      await afficher(tester, _Magasin(etat()), const PocLumoPage(), pleinePage: true);
      await tester.pump();

      final titre = tester.getSemantics(find.bySemanticsLabel('Lumo IA'));

      expect(titre.headingLevel, 1);
      await laisserFinir(tester);
      semantics.dispose();
    });

    testWidgets('« Écrire à mon conseiller » ouvre l’onglet Messages', (tester) async {
      final magasin = _Magasin(etat());
      assistant.accepterIntro();
      await afficher(tester, magasin, const PocLumoPage(), pleinePage: true);
      await tester.pump();
      await demander(tester, 'zzz');
      expect(find.text(PocAssistantTextes.rien), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.ecrireConseiller));

      expect(magasin.liens, [HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation)]);
      await laisserFinir(tester);
    });
  });

  group('l’accueil', () {
    test('le rendez-vous de la démo est dans cinq jours, jamais un week-end', () {
      // Jeudi 3 décembre 2026 → mardi 8.
      expect(PocAssistantTuileRendezVous.dateDuRendezVous(DateTime(2026, 12, 3, 9, 30)), DateTime(2026, 12, 8, 14));
      // Mardi 1er → dimanche 6, repoussé au lundi 7.
      expect(PocAssistantTuileRendezVous.dateDuRendezVous(DateTime(2026, 12, 1)), DateTime(2026, 12, 7, 14));
      // Lundi 30 novembre → samedi 5, repoussé au lundi 7.
      expect(PocAssistantTuileRendezVous.dateDuRendezVous(DateTime(2026, 11, 30, 23, 59)), DateTime(2026, 12, 7, 14));
      // Mardi 29 décembre → dimanche 3 janvier, repoussé au lundi 4.
      expect(PocAssistantTuileRendezVous.dateDuRendezVous(DateTime(2026, 12, 29)), DateTime(2027, 1, 4, 14));
    });

    testWidgets('hors démo, rien n’est ajouté', (tester) async {
      await afficher(tester, _Magasin(etat(modeDemo: false)), const PocAssistantAccueil());

      expect(find.byType(PocAssistantTuileRendezVous), findsNothing);
      expect(find.byType(PocAssistantLigneAccueil), findsNothing);
    });

    testWidgets('en démo : le rendez-vous, puis la ligne de l’assistant, sur une seule ligne', (tester) async {
      await withClock(
        Clock.fixed(DateTime(2026, 12, 3, 10)),
        () => afficher(tester, _Magasin(etat()), const PocAssistantAccueil()),
      );

      expect(find.text(PocAssistantTextes.rdvSurtitre), findsOneWidget);
      expect(find.text('mar.'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('déc.'), findsOneWidget);
      expect(find.text(PocAssistantTextes.rdvTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.rdvLieu(PocAssistantTextes.rdvFranceTravail)), findsOneWidget);
      expect(find.text(PocAssistantTextes.ligneInvite), findsOneWidget);
      expect(tester.widget<PocAssistantMarque>(find.byType(PocAssistantMarque)).pastille, isFalse);
      // Une ligne de 48 px, juste sous le rendez-vous : le plan d'action reste visible.
      expect(tester.getSize(find.byType(PocAssistantLigneAccueil)).height, 48);
      expect(
        tester.getTopLeft(find.byType(PocAssistantLigneAccueil)).dy,
        tester.getBottomLeft(find.byType(PocAssistantTuileRendezVous)).dy + 8,
      );
    });

    testWidgets('Mission Locale : le rendez-vous est à la Mission Locale', (tester) async {
      await afficher(tester, _Magasin(etat(missionLocale: true)), const PocAssistantAccueil());

      expect(find.text(PocAssistantTextes.rdvLieu(PocAssistantTextes.rdvMissionLocale)), findsOneWidget);
    });

    testWidgets('le rendez-vous mène à l’agenda', (tester) async {
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, const PocAssistantAccueil());

      await tester.tap(find.byType(PocAssistantTuileRendezVous));
      await tester.pump();

      expect(magasin.liens, [HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation)]);
    });

    testWidgets('la ligne : la présentation la première fois, puis l’onglet Lumo s’ouvre', (tester) async {
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, const PocAssistantAccueil());

      await tester.tap(find.byType(PocAssistantLigneAccueil));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.introTitre), findsOneWidget);
      expect(magasin.liens, isEmpty);

      await tester.tap(find.text(PocAssistantTextes.introCestParti));
      await tester.pumpAndSettle();

      expect(assistant.introVue, isTrue);
      expect(magasin.liens, [HandleDeepLinkAction(PocAssistantDeepLink(), DeepLinkOrigin.inAppNavigation)]);
      await laisserFinir(tester);
    });

    testWidgets('la présentation quittée par « retour » : rien ne s’ouvre', (tester) async {
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, const PocAssistantAccueil());
      await tester.tap(find.byType(PocAssistantLigneAccueil));
      await tester.pumpAndSettle();

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      expect(assistant.introVue, isFalse);
      expect(magasin.liens, isEmpty);
      await laisserFinir(tester);
    });

    testWidgets('la présentation déjà vue, la ligne ouvre tout de suite l’assistant', (tester) async {
      assistant.accepterIntro();
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, const PocAssistantAccueil());

      await tester.tap(find.byType(PocAssistantLigneAccueil));
      await tester.pump();

      expect(find.text(PocAssistantTextes.introTitre), findsNothing);
      expect(magasin.liens, [HandleDeepLinkAction(PocAssistantDeepLink(), DeepLinkOrigin.inAppNavigation)]);
    });

    testWidgets('le lendemain, la ligne porte le mot de l’assistant et un point rouge', (tester) async {
      await afficher(tester, _Magasin(etat()), const PocAssistantAccueil());

      assistant.passerAuLendemain(contexte());
      await tester.pump();

      expect(find.text(PocAssistantTextes.ligneInvite), findsNothing);
      expect(find.text(PocAssistantTextes.ligneFil('ton permis')), findsOneWidget);
      expect(tester.widget<PocAssistantMarque>(find.byType(PocAssistantMarque)).pastille, isTrue);
      expect(tester.getSize(find.byType(PocAssistantLigneAccueil)).height, 48);

      // Le rappel coupé dans les réglages, la ligne reprend son invite.
      assistant.reglerRappelsAccueil(false);
      await tester.pump();

      expect(find.text(PocAssistantTextes.ligneInvite), findsOneWidget);
      expect(tester.widget<PocAssistantMarque>(find.byType(PocAssistantMarque)).pastille, isFalse);
    });
  });

  group('la notification du lendemain, imitée dans l’app', () {
    final titre = PocAssistantTextes.notificationFilTitre('ton permis');
    const ecran = PocAssistantNotificationHote(child: Center(child: Text('accueil')));

    /// Elle se prépare au-dessus de l'écran, puis glisse en place.
    Future<void> attendreLaNotification(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpAndSettle();
    }

    testWidgets('hors démo, l’écran est rendu tel quel', (tester) async {
      await afficher(tester, _Magasin(etat(modeDemo: false)), ecran);
      assistant.passerAuLendemain(contexte());
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('accueil'), findsOneWidget);
      expect(find.text(titre), findsNothing);
      expect(
        find.descendant(of: find.byType(PocAssistantNotificationHote), matching: find.byType(Stack)),
        findsNothing,
      );
    });

    testWidgets('elle arrive par le haut, puis repart seule', (tester) async {
      await afficher(tester, _Magasin(etat()), ecran);
      expect(find.text(titre), findsNothing);

      assistant.passerAuLendemain(contexte());
      await attendreLaNotification(tester);

      expect(find.text('accueil'), findsOneWidget);
      expect(find.text(titre).hitTestable(), findsOneWidget);
      expect(find.text(PocAssistantTextes.notificationFilCorps).hitTestable(), findsOneWidget);
      expect(
        find.text('${PocAssistantTextes.notificationMarque} · ${PocAssistantTextes.notificationMaintenant}'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(titre).hitTestable(), findsNothing);
      expect(assistant.notification, isNull);
      // Seule la notification est partie : la ligne de l'accueil garde le rappel.
      expect(assistant.motAccueil, PocAssistantTextes.ligneFil('ton permis'));
    });

    testWidgets('revenu sur l’accueil après « Passer au lendemain », le jeune la voit arriver', (tester) async {
      assistant.passerAuLendemain(contexte());

      await afficher(tester, _Magasin(etat()), ecran);
      await attendreLaNotification(tester);

      expect(find.text(titre).hitTestable(), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('la toucher ouvre l’assistant', (tester) async {
      assistant.accepterIntro();
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, ecran);
      assistant.passerAuLendemain(contexte());
      await attendreLaNotification(tester);

      await tester.tap(find.text(titre));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(assistant.notification, isNull);
      expect(find.text(titre).hitTestable(), findsNothing);
      expect(magasin.liens, [HandleDeepLinkAction(PocAssistantDeepLink(), DeepLinkOrigin.inAppNavigation)]);
      await laisserFinir(tester);
    });

    testWidgets('un geste vers le haut l’écarte', (tester) async {
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, ecran);
      assistant.passerAuLendemain(contexte());
      await attendreLaNotification(tester);

      await tester.fling(find.text(titre), const Offset(0, -60), 800);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(assistant.notification, isNull);
      expect(find.text(titre).hitTestable(), findsNothing);
      expect(magasin.liens, isEmpty);
      await laisserFinir(tester);
    });

    testWidgets('les rappels par notification coupés, elle n’arrive pas', (tester) async {
      await afficher(tester, _Magasin(etat()), ecran);
      assistant.reglerRappelsNotification(false);

      assistant.passerAuLendemain(contexte());
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(titre), findsNothing);
      expect(assistant.motAccueil, PocAssistantTextes.ligneFil('ton permis'));
    });
  });

  group('les réglages de l’assistant', () {
    Future<_Magasin> ouvrirLesReglages(WidgetTester tester, {bool sansPlan = false}) async {
      final magasin = _Magasin(etat(sansPlan: sansPlan));
      await afficher(tester, magasin, const PocAssistantReglagesPage(), pleinePage: true);
      await tester.pump(const Duration(milliseconds: 150));
      return magasin;
    }

    testWidgets('chaque rappel se coupe d’un toucher', (tester) async {
      await ouvrirLesReglages(tester);
      expect(find.text(PocAssistantTextes.reglagesTitre), findsOneWidget);
      expect(assistant.rappelsAccueil, isTrue);
      expect(assistant.rappelsNotification, isTrue);

      await toucher(tester, find.text(PocAssistantTextes.reglagesAccueil));

      expect(assistant.rappelsAccueil, isFalse);
      expect(assistant.rappelsNotification, isTrue);

      await toucher(tester, find.text(PocAssistantTextes.reglagesNotification));

      expect(assistant.rappelsNotification, isFalse);

      await toucher(tester, find.text(PocAssistantTextes.reglagesAccueil));

      expect(assistant.rappelsAccueil, isTrue);
      await laisserFinir(tester);
    });

    testWidgets('« Ce que fait l’assistant » rouvre la présentation', (tester) async {
      await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.reglagesCeQuIlFait));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.introTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.introConseiller), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('« Comment mes données sont utilisées » ouvre l’explication', (tester) async {
      await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.donneesTitre));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.donneesMessages), findsOneWidget);
      expect(find.text(PocAssistantTextes.donneesEffacer), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('effacer la conversation demande une confirmation', (tester) async {
      assistant.ouvrir(contexte());
      await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.reglagesEffacer));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.effacerTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.effacerTexte), findsOneWidget);

      // « Annuler » : rien n'est effacé.
      await tester.tap(find.text(Strings.cancelLabel));
      await tester.pumpAndSettle();

      expect(assistant.fil, isNotEmpty);

      await toucher(tester, find.text(PocAssistantTextes.reglagesEffacer));
      await tester.pumpAndSettle();
      await tester.tap(find.text(PocAssistantTextes.effacerConfirmer));
      await tester.pumpAndSettle();

      expect(assistant.fil, isEmpty);
      expect(find.text(PocAssistantTextes.effacerFait), findsOneWidget);
      // Les réglages, eux, ne bougent pas.
      expect(assistant.rappelsAccueil, isTrue);

      clearAllSnackBars();
      await tester.pumpAndSettle();
      await laisserFinir(tester);
    });

    testWidgets('« Passer au lendemain » ramène à l’accueil, où le rappel attend', (tester) async {
      final magasin = await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.demoLendemain));

      expect(assistant.jour, 1);
      expect(assistant.motAccueil, PocAssistantTextes.ligneFil('ton permis'));
      expect(magasin.liens, [HandleDeepLinkAction(PocAccueilDeepLink(), DeepLinkOrigin.inAppNavigation)]);
      expect(find.text(PocAssistantTextes.demoLendemainSansRappel), findsNothing);
      await laisserFinir(tester);
    });

    testWidgets('« Passer au lendemain » sans rien à rappeler : le jeune reste sur la page, qui le dit', (
      tester,
    ) async {
      final magasin = await ouvrirLesReglages(tester, sansPlan: true);

      await toucher(tester, find.text(PocAssistantTextes.demoLendemain));

      expect(assistant.jour, 1);
      expect(find.text(PocAssistantTextes.demoLendemainSansRappel), findsOneWidget);
      expect(magasin.liens, isEmpty);
      await laisserFinir(tester);
    });

    testWidgets('« Simuler une panne » prépare la prochaine demande', (tester) async {
      await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.demoPanne));

      expect(assistant.panneSimulee, isTrue);
      await laisserFinir(tester);
    });
  });
}
