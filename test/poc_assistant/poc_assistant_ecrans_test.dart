import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_declaration_state.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/criteres_recherche_persist/criteres_recherche_persist_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/criteres_recherche_utilisateur.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_demarrage.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_fil.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_accueil.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_cartes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_conversation.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fil.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_reglages_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_saisie.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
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

/// Un test d'écran. Les annonces au lecteur d'écran et la prise de focus des titres partent avec un léger retard :
/// le test les laisse finir avant de rendre la main.
void testEcran(String description, Future<void> Function(WidgetTester tester) corps) {
  testWidgets(description, (tester) async {
    await corps(tester);
    await tester.pump(const Duration(seconds: 1));
  });
}

void main() {
  // Le plan, les offres et les événements du jeune fictif sont lus dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  const permis = 'demo-tache-178';
  const lienPermis = 'https://mes-aides.francetravail.fr/mobilite/financer-vos-permis';
  // Le jeune des tests s'appelle « F ».
  const prenom = 'F';
  // La candidature sans réponse du scénario de la démo.
  const candidature = pocAssistantCandidatureDeDemo;
  const lille = QuestionnaireCommune(code: '59350', nom: 'Lille', codePostal: '59000');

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

  AppState etat({
    bool modeDemo = true,
    bool missionLocale = false,
    bool invite = false,
    ActionPlan? avecPlan,
    QuestionnaireCommune? habitation,
  }) {
    final connecte = invite
        ? givenState().loggedInUser(loginMode: LoginMode.INVITE)
        : missionLocale
        ? givenState().loggedInMiloUser()
        : givenState().loggedInPoleEmploiUser();
    var state = modeDemo ? connecte.withDemoMode() : connecte;
    if (habitation != null) {
      state = state.withOnboardingQuestionnaire(
        finished: true,
        answers: OnboardingQuestionnaireAnswers(habitation: habitation),
      );
    }
    return state.copyWith(actionPlanState: ActionPlanSuccessState(avecPlan ?? plan));
  }

  PocAssistantContexte contexte() => PocAssistantContexte(plan: plan, prenom: prenom);

  /// Le jeune a accepté les rappels de Lumo ([notification] : aussi par notification).
  void activerLesRappels({bool notification = false}) {
    assistant.reglerRappelsAccueil(true);
    if (notification) assistant.reglerRappelsNotification(true);
  }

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

  /// La conversation, présentation de Lumo déjà vue.
  Future<void> ouvrirLaConversation(WidgetTester tester, _Magasin magasin) async {
    assistant.accepterIntro();
    await afficher(tester, magasin, const PocAssistantConversation());
    await tester.pump();
  }

  Future<void> attendreLaReponse(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
    // Le fil finit de défiler jusqu'à la réponse : tant qu'il défile, un appui sur une carte est ignoré.
    await tester.pump(const Duration(milliseconds: 300));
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

  group('le démarrage (maquette O1)', () {
    testEcran('à la première ouverture, Lumo se présente dans une fenêtre du bas', (tester) async {
      await afficher(tester, _Magasin(etat()), const PocAssistantOnglet());
      await tester.pumpAndSettle();

      expect(find.byType(PocLumoDemarrage), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoSalut), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoRole), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoIaTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoIaTexte), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoGardeTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoGardeTexte), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoAlbert), findsOneWidget);
      expect(assistant.introVue, isFalse);

      await tester.tap(find.text(PocAssistantTextes.introCestParti));
      await tester.pumpAndSettle();

      expect(find.byType(PocLumoDemarrage), findsNothing);
      expect(assistant.introVue, isTrue);
      // Derrière la fenêtre, Lumo avait déjà dit bonjour.
      expect(find.text(PocAssistantTextes.salutTitre(prenom)), findsOneWidget);
    });

    testEcran('« Comment tes infos sont utilisées » ouvre l’explication', (tester) async {
      await afficher(tester, _Magasin(etat()), const PocAssistantOnglet());
      await tester.pumpAndSettle();

      await tester.tap(find.text(PocAssistantTextes.lumoInfos));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.donneesMessages), findsOneWidget);
    });

    testEcran('la présentation déjà vue ne revient pas', (tester) async {
      assistant.accepterIntro();

      await afficher(tester, _Magasin(etat()), const PocAssistantOnglet());
      await tester.pumpAndSettle();

      expect(find.byType(PocLumoDemarrage), findsNothing);
      expect(find.text(PocAssistantTextes.salutTitre(prenom)), findsOneWidget);
    });
  });

  group('la conversation', () {
    test('l’heure d’un message de Lumo s’écrit « 14 h 02 »', () {
      expect(PocAssistantConversation.heure(DateTime(2026, 12, 11, 14, 2)), '14 h 02');
      expect(PocAssistantConversation.heure(DateTime(2026, 12, 11, 9, 30)), '9 h 30');
    });

    testEcran('le bonjour (maquette O2) : la note « écrit par une IA », puis quatre questions à toucher', (
      tester,
    ) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(find.text(PocAssistantTextes.aujourdhui), findsOneWidget);
      // Le lien « En savoir plus » suit la phrase, dans le même texte.
      final note = find.descendant(
        of: find.byType(LumoNoteIa),
        matching: find.textContaining(PocAssistantTextes.noteIa, findRichText: true),
      );
      expect(note, findsOneWidget);
      expect(
        find.descendant(of: find.byType(LumoNoteIa), matching: find.text(PocAssistantTextes.noteIaLien)),
        findsOneWidget,
      );
      expect(find.text(PocAssistantTextes.salutTitre(prenom)), findsOneWidget);
      expect(find.text(PocAssistantTextes.salutTexte), findsOneWidget);
      expect(find.text(PocAssistantTextes.parQuoiCommencer), findsOneWidget);
      expect(find.byType(LumoOptionsDeQuestion), findsOneWidget);
      for (final question in const [
        PocAssistantTextes.demandePermis,
        PocAssistantTextes.demandeMetier,
        PocAssistantTextes.demandeBenevolat,
        PocAssistantTextes.demandeBilan,
      ]) {
        expect(find.text(question), findsOneWidget, reason: question);
      }
      // Quatre lignes au plus : les autres demandes du plan ne sont pas proposées ici.
      expect(find.text(PocAssistantTextes.demandeFinDeMois), findsNothing);
      expect(find.text(PocAssistantTextes.indiceEcrire), findsOneWidget);
      // Le bonjour, puis la question : deux messages de Lumo, chacun sous sa signature.
      expect(find.byType(LumoSignature), findsNWidgets(2));
    });

    testEcran('le champ : un seul bouton, le micro puis « Envoyer » ; la mention arrive avec le premier message', (
      tester,
    ) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(find.text(PocAssistantTextes.saisieLabel), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.dicter), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.envoyer), findsNothing);
      // Sans l'essai « Albert », pas de photo de CV à joindre.
      expect(find.byTooltip(PocAssistantTextes.cvJoindre), findsNothing);
      // Tant que le bonjour est seul, la note en tête du fil suffit.
      expect(find.text(PocAssistantTextes.saisieMention), findsNothing);

      await tester.enterText(find.byType(EditableText), 'Merci');
      await tester.pump();

      expect(find.byTooltip(PocAssistantTextes.dicter), findsNothing);
      expect(find.byTooltip(PocAssistantTextes.envoyer), findsOneWidget);

      await tester.tap(find.byTooltip(PocAssistantTextes.envoyer));
      await tester.pump();
      await attendreLaReponse(tester);

      expect(find.text(PocAssistantTextes.merci), findsOneWidget);
      expect(find.text(PocAssistantTextes.saisieMention), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.dicter), findsOneWidget);
    });

    testEcran('« En savoir plus », dans la note du haut, ouvre l’explication', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.text(PocAssistantTextes.noteIaLien));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.donneesMessages), findsOneWidget);
    });

    testEcran('A11y : la note et son lien « En savoir plus » se lisent d’un trait, comme un lien', (tester) async {
      final semantics = tester.ensureSemantics();
      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(
        tester.getSemantics(find.text(PocAssistantTextes.noteIaLien)),
        isSemantics(
          label: '${PocAssistantTextes.noteIa} \n${PocAssistantTextes.noteIaLien}',
          isLink: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testEcran('A11y : chaque question du bonjour est un bouton, nommé par la question', (tester) async {
      final semantics = tester.ensureSemantics();
      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(
        tester.getSemantics(find.bySemanticsLabel(PocAssistantTextes.demandePermis)),
        isSemantics(label: PocAssistantTextes.demandePermis, isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testEcran('une demande écrite reçoit deux actions du plan, avec leurs sources et « Cette réponse t’aide ? »', (
      tester,
    ) async {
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
      // Ce que Lumo a regardé, et l'avis du jeune : une fois, sous la réponse.
      expect(find.byType(LumoSources), findsOneWidget);
      expect(find.text(PocAssistantTextes.sources), findsOneWidget);
      expect(find.text(PocAssistantTextes.avisQuestion), findsOneWidget);
      // Comme sur la maquette, pas d'heure sous le message du jeune.
      expect(find.byType(PocAssistantLegende), findsNothing);
    });

    testEcran('une question du bonjour se touche au lieu de s’écrire', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.text(PocAssistantTextes.demandeBilan));
      await attendreLaReponse(tester);

      expect(find.text(PocAssistantTextes.bilan(3, 25)), findsOneWidget);
      expect(find.text(PocAssistantTextes.queFaireEnsuite), findsOneWidget);
      // Une ligne par objectif du plan, avec son avancement.
      expect(find.text(Strings.inviteAccueilProgressBadge(0, 6)), findsOneWidget);
      expect(find.byType(LumoOptionsDeQuestion), findsNothing);
    });

    testEcran('« Pour aller plus loin » (maquette A3) : deux autres questions, en tags', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);
      // Sous la première réponse, Lumo propose ses rappels : les suites attendent la réponse suivante.
      expect(find.text(PocAssistantTextes.pourAllerPlusLoin), findsNothing);

      await demander(tester, PocAssistantTextes.demandeBenevolat);

      expect(find.text(PocAssistantTextes.pourAllerPlusLoin), findsOneWidget);
      expect(find.text(PocAssistantTextes.demandeMetier), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.demandeMetier));
      await attendreLaReponse(tester);

      // « Quel métier est fait pour moi ? » : Lumo propose le test des métiers.
      expect(find.text(ParcoursMetiersTextes.assistantReponse), findsOneWidget);
    });

    testEcran('au retour d’un site, « Tu as pu le faire ? » ; « Pas encore » propose un rappel', (tester) async {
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
    });

    testEcran('sans avoir quitté l’app, la question n’est pas posée', (tester) async {
      PocAssistantConversation.ouvrirLien = (url) async => false;
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);

      await toucher(tester, find.text(PocAssistantTextes.ouvrir).first);
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.faitTitre), findsNothing);
      expect(assistant.actionOuverte, isNull);
    });

    testEcran('« Ce n’est pas pour moi » retire l’action du plan, « Annuler » la remet', (tester) async {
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
    });

    testEcran('« Oui, c’est fait » : la déclaration s’ouvre sur « Aujourd’hui », puis bravo et la suite', (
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
    });

    testEcran('la déclaration refermée sans enregistrer : la conversation reprend où elle en était', (tester) async {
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
    });

    testEcran('une action absente du plan peut y être ajoutée', (tester) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);

      await demander(tester, 'Et le service militaire volontaire ?');

      expect(find.text(PocAssistantTextes.smv), findsOneWidget);
      expect(find.text('Je me renseigne sur le Service Militaire Volontaire'), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      expect(find.text(PocAssistantTextes.actionAjoutee), findsOneWidget);
      expect(find.text(PocAssistantTextes.reponseAjout), findsOneWidget);
      expect(magasin.actions.whereType<OnboardingQuestionnaireRequestAction>(), hasLength(1));
      // L'accueil n'annonce que les rappels de Lumo.
      expect(assistant.motAccueil, isNull);
      // Le plan de la démo a un objectif de plus, avec cette action.
      final planApres = await planDeLaDemo(tester);
      expect(planApres.findAction(pocAssistantSmvId), isNotNull);
      expect(planApres.objectives.length, plan.objectives.length + 1);
    });

    testEcran('l’action ajoutée passe à « Dans ton plan » sans attendre ; retirée plus tard, elle se rajoute', (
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

    testEcran('chercher un emploi : deux offres, puis un objectif proposé qui rejoint le plan', (tester) async {
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);

      await demander(tester, 'Je cherche un boulot');

      expect(find.text(PocAssistantTextes.offres), findsOneWidget);
      expect(find.byType(PocAssistantCarteOffre), findsNWidgets(2));
      expect(find.textContaining(PocAssistantTextes.voirToutesLesOffres), findsOneWidget);
      expect(find.text(PocAssistantTextes.objectifAbsent('Trouver un emploi')), findsOneWidget);
      expect(find.text(PocAssistantTextes.autresSuggestions(3)), findsOneWidget);
      // La carte de l'objectif attend une réponse : rien d'autre n'est proposé en dessous.
      expect(find.text(PocAssistantTextes.pourAllerPlusLoin), findsNothing);
      expect(find.byType(LumoPropositionRappels), findsNothing);

      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      expect(find.text(PocAssistantTextes.objectifAjoute), findsOneWidget);
      expect(find.text(PocAssistantTextes.reponseObjectifAjoute), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNothing);
      expect(find.text(PocAssistantTextes.dansTonPlan.toUpperCase()), findsOneWidget);
      expect(assistant.estNouveau(pocAssistantObjectifEmploiId), isTrue);
      expect(magasin.actions.whereType<OnboardingQuestionnaireRequestAction>(), hasLength(1));
      expect((await planDeLaDemo(tester)).findObjective(pocAssistantObjectifEmploiId)?.totalCount, 6);
    });

    testEcran('l’objectif proposé peut être refusé', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, 'Je cherche un boulot');

      await toucher(tester, find.text(PocAssistantTextes.nonMerci));

      expect(find.text(PocAssistantTextes.reponseObjectifRefuse), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNothing);
      expect(assistant.estNouveau(pocAssistantObjectifEmploiId), isFalse);
    });

    testEcran('des mots de détresse : les numéros d’aide s’affichent tout de suite', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await tester.enterText(find.byType(EditableText), "J'en peux plus");
      await tester.pump();
      await tester.tap(find.byTooltip(PocAssistantTextes.envoyer));
      await tester.pump();

      // Pas de « Je cherche… » : le message est fixe, et il n'est pas signé « Lumo ».
      expect(find.text(PocAssistantTextes.recherche), findsNothing);
      expect(find.text(PocAssistantTextes.securiteSignature), findsOneWidget);
      expect(find.text(PocAssistantTextes.securiteTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.securiteTexte), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.securiteAppeler3114));

      expect(liensOuverts, ['tel:3114']);
    });

    testEcran('une panne garde le message, « Réessayer » le renvoie', (tester) async {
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

    testEcran('un pouce dit si la réponse aide', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);
      final reponse = assistant.fil.whereType<PocAssistantMessageIa>().lastWhere(
        (message) => message.pieces.any((piece) => piece is PocAssistantPieceService),
      );

      // Ni le bonjour ni la proposition de rappels ne se notent : un seul couple de pouces, sous la réponse.
      await toucher(tester, find.byTooltip(PocAssistantTextes.pouceOui));

      expect(assistant.avis(reponse.id), isTrue);

      await toucher(tester, find.byTooltip(PocAssistantTextes.pouceNon));

      expect(assistant.avis(reponse.id), isFalse);
    });

    testEcran('la demande peut être dictée', (tester) async {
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
      // Ce qui a été dicté est prêt à partir.
      expect(find.byTooltip(PocAssistantTextes.envoyer), findsOneWidget);
    });

    testEcran('sans dictée sur le téléphone, un message le dit', (tester) async {
      PocAssistantDictee.fabrique = () => _FausseDictee(disponible: false);
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await tester.tap(find.byTooltip(PocAssistantTextes.dicter));
      await tester.pump();

      expect(find.text(PocAssistantTextes.dicteeIndisponible), findsOneWidget);
      expect(find.text(PocAssistantTextes.saisieLabel), findsOneWidget);
    });

    testEcran('une alternance de cariste (maquette A3) : la recherche préparée, puis « Créer une alerte »', (
      tester,
    ) async {
      await ouvrirLaConversation(tester, _Magasin(etat(habitation: lille)));

      await demander(tester, 'Une alternance de cariste près de chez moi');

      expect(
        find.text(PocAssistantTextes.alternanceReponse(logistique: true, presDeChezToi: true)),
        findsOneWidget,
      );
      expect(find.text(PocAssistantTextes.pointAlternance), findsOneWidget);
      expect(find.text(PocAssistantTextes.pointAlerte), findsOneWidget);
      final carte = find.byType(LumoCarteRecherche);
      expect(carte, findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.tagAlternance)), findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text('Cariste')), findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.autourDe('Lille'))), findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.rappelOffresTitre)), findsOneWidget);
      // L'app connaît Lille pour ce jeune : l'écran de recherche s'ouvrira rempli, et la carte le dit.
      expect(find.text(PocAssistantTextes.rechercheDescriptionPrete), findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.voirLesOffres)), findsOneWidget);
      expect(find.text(PocAssistantTextes.creerUneAlerte), findsOneWidget);
      expect(
        find.descendant(of: find.byType(LumoSources), matching: find.text(PocAssistantTextes.sourceRecherche)),
        findsOneWidget,
      );
    });

    testEcran('la carte écrit le rayon que la recherche appliquera : celui de la dernière recherche du jeune', (
      tester,
    ) async {
      final avecRayon = etat(habitation: lille).copyWith(
        criteresRecherchePersistState: CriteresRecherchePersistSuccessState(
          const CriteresRechercheUtilisateur(rayon: 20),
        ),
      );
      await ouvrirLaConversation(tester, _Magasin(avecRayon));

      await demander(tester, 'Une alternance de cariste près de chez moi');

      final carte = find.byType(LumoCarteRecherche);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.autourDe('Lille', 20))), findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.autourDe('Lille'))), findsNothing);
    });

    testEcran('un invité n’a pas d’alertes : « Créer une alerte » ne lui est pas proposé', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat(invite: true, habitation: lille)));

      await demander(tester, 'Une alternance de cariste près de chez moi');

      expect(find.byType(LumoCarteRecherche), findsOneWidget);
      expect(find.text(PocAssistantTextes.creerUneAlerte), findsNothing);
    });

    testEcran('la conversation effacée, Lumo accueille de nouveau le jeune, avec « Pour toi »', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, 'Merci');
      expect(find.text(PocAssistantTextes.merci), findsOneWidget);

      assistant.effacer();
      await tester.pump();
      await tester.pump();

      expect(find.text(PocAssistantTextes.merci), findsNothing);
      expect(find.byType(LumoPourToi), findsOneWidget);
      expect(find.text(PocAssistantTextes.poseTaQuestion), findsOneWidget);
    });
  });

  group('les rappels, dans la conversation', () {
    testEcran('après la première réponse, Lumo propose ses rappels (maquette O3)', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await demander(tester, PocAssistantTextes.demandePermis);

      expect(find.text(PocAssistantTextes.rappelsProposition), findsOneWidget);
      expect(find.byType(LumoPropositionRappels), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsQuand), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsCandidature), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsAction), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsRdv), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsCeQueJeRegarde), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsOui), findsOneWidget);
      expect(find.text(PocAssistantTextes.pasMaintenant), findsOneWidget);
      // Tant que le jeune n'a rien dit, rien n'est activé.
      expect(assistant.rappelsAccueil, isFalse);
    });

    testEcran('« Oui, active les rappels » : c’est noté (maquette O4), et la fréquence se change dans les réglages', (
      tester,
    ) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);

      await toucher(tester, find.text(PocAssistantTextes.rappelsOui));
      await attendreLaReponse(tester);

      expect(assistant.rappelsAccueil, isTrue);
      expect(assistant.rappelsNotification, isFalse);
      // Le bouton a laissé la place à « Rappels activés » ; la réponse du jeune, elle, reste dans le fil.
      expect(find.text(PocAssistantTextes.rappelsOui), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsActives), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsNoteTitre), findsOneWidget);
      expect(
        find.text('${PocAssistantTextes.rappelsNoteTexte}\n\n${PocAssistantTextes.rappelsFrequenceTexte(2)}'),
        findsOneWidget,
      );
      expect(find.text(PocAssistantTextes.rappelsAussiNotification), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsArreter), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.rappelsChangerFrequence));
      await tester.pumpAndSettle();

      expect(find.byType(PocAssistantReglagesPage), findsOneWidget);
      expect(find.text(PocAssistantTextes.reglagesFrequence), findsOneWidget);
    });

    testEcran('« Me prévenir aussi par notification » l’active, et le dit', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);
      await toucher(tester, find.text(PocAssistantTextes.rappelsOui));
      await attendreLaReponse(tester);

      await toucher(tester, find.text(PocAssistantTextes.rappelsAussiNotification));
      await attendreLaReponse(tester);

      expect(assistant.rappelsNotification, isTrue);
      expect(find.text(PocAssistantTextes.rappelsNotificationActivee), findsOneWidget);
    });

    testEcran('« Pas maintenant » : Lumo n’insiste pas', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await demander(tester, PocAssistantTextes.demandePermis);

      await toucher(tester, find.text(PocAssistantTextes.pasMaintenant));
      await attendreLaReponse(tester);

      expect(assistant.rappelsAccueil, isFalse);
      expect(find.text(PocAssistantTextes.rappelsRefuses), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelsOui), findsNothing);
      // La réponse du jeune, et l'état de la carte.
      expect(find.text(PocAssistantTextes.pasMaintenant), findsNWidgets(2));
    });

    testEcran('le lendemain (maquette R2) : le rappel s’écrit dans un fil neuf, signé « Rappel »', (tester) async {
      assistant.ouvrir(contexte());
      activerLesRappels();
      expect(assistant.passerAuLendemain(contexte()), isTrue);

      await ouvrirLaConversation(tester, _Magasin(etat()));

      // La conversation de la veille est effacée : un seul jour, « Aujourd'hui ».
      expect(find.text(PocAssistantTextes.aujourdhui), findsOneWidget);
      expect(find.text(PocAssistantTextes.hier), findsNothing);
      expect(find.text(PocAssistantTextes.salutTexte), findsNothing);
      expect(
        find.text(PocAssistantTextes.rappelCandidature(prenom, candidature.entreprise, candidature.jours)),
        findsOneWidget,
      );
      expect(find.text('· ${PocAssistantTextes.rappelSignature}'), findsOneWidget);
      expect(find.text(PocAssistantTextes.relanceOui), findsOneWidget);
      expect(find.text(PocAssistantTextes.plusTard), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourquoiRappel), findsOneWidget);
      expect(find.text(PocAssistantTextes.indiceAutreQuestion), findsOneWidget);
      // Un rappel que Lumo écrit de lui-même ne se note pas.
      expect(find.text(PocAssistantTextes.avisQuestion), findsNothing);
      // Le rappel est lu : l'accueil n'a plus rien à signaler.
      expect(assistant.motAccueil, isNull);
      expect(assistant.notification, isNull);
    });

    testEcran('« Oui, prépare un message » (maquette B1) : la relance à copier, puis les nouvelles offres', (
      tester,
    ) async {
      String? copie;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (appel) async {
        if (appel.method == 'Clipboard.setData') copie = (appel.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      assistant.ouvrir(contexte());
      activerLesRappels();
      assistant.passerAuLendemain(contexte());
      await ouvrirLaConversation(tester, _Magasin(etat(habitation: lille)));

      await toucher(tester, find.text(PocAssistantTextes.relanceOui));
      await attendreLaReponse(tester);

      final message = PocAssistantTextes.relanceMessage(candidature.poste, candidature.entreprise, candidature.jours);
      expect(find.text(PocAssistantTextes.relanceIntro), findsOneWidget);
      expect(find.byType(LumoCarteRelance), findsOneWidget);
      expect(find.text(PocAssistantTextes.relanceTitre), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(find.text(PocAssistantTextes.relanceConseil), findsOneWidget);
      // Le second rappel du jour : les nouvelles offres, avec leur recherche déjà remplie.
      expect(find.text(PocAssistantTextes.rappelOffres), findsOneWidget);
      final carte = find.byType(LumoCarteRecherche);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.rappelOffresTitre)), findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.autourDe('Lille', 30))), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelOffresDescription), findsOneWidget);
      expect(find.text(PocAssistantTextes.offresPasInteresse), findsOneWidget);
      expect(find.text(PocAssistantTextes.rappelAutreQuestion), findsOneWidget);
      expect(find.text(PocAssistantTextes.besoinDUnePersonne), findsOneWidget);
      // « Créer une alerte » suit une réponse (maquette A3), pas un rappel.
      expect(find.text(PocAssistantTextes.creerUneAlerte), findsNothing);

      await toucher(tester, find.text(PocAssistantTextes.relanceCopier));
      await tester.pump();

      // Le message part dans le presse-papiers : le jeune le colle où il veut, et l'envoie lui-même.
      expect(copie, message);
      expect(find.text(PocAssistantTextes.relanceCopie), findsOneWidget);

      clearAllSnackBars();
      await tester.pumpAndSettle();
    });

    testEcran('« Pourquoi ce rappel ? » : Lumo dit ce qu’il sait, et ce qu’il ne sait pas', (tester) async {
      assistant.ouvrir(contexte());
      activerLesRappels();
      assistant.passerAuLendemain(contexte());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.text(PocAssistantTextes.pourquoiRappel));
      await attendreLaReponse(tester);

      expect(
        find.text(PocAssistantTextes.reponsePourquoiRappel(candidature.entreprise, candidature.jours)),
        findsOneWidget,
      );
      // La question reste posée.
      expect(find.text(PocAssistantTextes.relanceOui), findsOneWidget);
    });
  });

  group('« Pour toi » (maquette A1)', () {
    /// Le jeune revient le lendemain ; Lumo n'a pas de rappel à lui écrire.
    Future<void> revenirLeLendemain(WidgetTester tester) async {
      assistant.ouvrir(contexte());
      expect(assistant.passerAuLendemain(contexte()), isFalse);
      await ouvrirLaConversation(tester, _Magasin(etat()));
    }

    testEcran('au retour du jeune : trois suggestions, puis « Pose ta question »', (tester) async {
      await revenirLeLendemain(tester);

      expect(find.byType(LumoPourToi), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourToi), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourToiNombre(3)), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourToiDApres), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourToiOffresTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourToiRelanceTitre(candidature.entreprise)), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourToiEvenementSurtitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourquoiSuggestion), findsNWidgets(3));
      expect(find.text(PocAssistantTextes.poseTaQuestion), findsOneWidget);
      expect(find.text(PocAssistantTextes.poseTaQuestionAide), findsOneWidget);
      expect(find.text(PocAssistantTextes.questionAlternance), findsOneWidget);
      expect(find.text(PocAssistantTextes.questionPermis), findsOneWidget);
      expect(find.text(PocAssistantTextes.besoinDUnePersonne), findsOneWidget);
      // Ni bonjour, ni séparateur de date : le jeune n'a encore rien écrit aujourd'hui.
      expect(find.text(PocAssistantTextes.salutTexte), findsNothing);
      expect(find.text(PocAssistantTextes.aujourdhui), findsNothing);
      expect(find.text(PocAssistantTextes.saisieMention), findsOneWidget);
    });

    testEcran('« Plus tard » retire une carte ; « Pourquoi cette suggestion ? » fait répondre Lumo', (tester) async {
      await revenirLeLendemain(tester);

      await toucher(tester, find.text(PocAssistantTextes.plusTard).first);

      expect(find.text(PocAssistantTextes.pourToiOffresTitre), findsNothing);
      expect(find.text(PocAssistantTextes.pourToiNombre(2)), findsOneWidget);

      // La première carte est maintenant celle de la relance.
      await toucher(tester, find.text(PocAssistantTextes.pourquoiSuggestion).first);
      await attendreLaReponse(tester);

      expect(
        find.text(PocAssistantTextes.pourToiRelancePourquoi(candidature.entreprise, candidature.jours)),
        findsOneWidget,
      );
    });

    testEcran('« Écrire la relance » : le message à copier, et la carte quitte « Pour toi »', (tester) async {
      await revenirLeLendemain(tester);

      await toucher(tester, find.text(PocAssistantTextes.pourToiRelanceAction));
      await attendreLaReponse(tester);

      expect(find.byType(LumoCarteRelance), findsOneWidget);
      expect(find.text(PocAssistantTextes.relanceCopier), findsOneWidget);
      // Le bouton de la carte est parti avec elle ; il reste la réponse du jeune.
      expect(find.text(PocAssistantTextes.pourToiRelanceAction), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourToiNombre(2)), findsOneWidget);
      // Les nouvelles offres ne s'annoncent que dans la conversation ouverte par le rappel de la candidature.
      expect(find.text(PocAssistantTextes.rappelOffres), findsNothing);
    });

    testEcran('« Écrire à mon conseiller » mène à la messagerie', (tester) async {
      final magasin = _Magasin(etat());
      assistant.ouvrir(contexte());
      assistant.passerAuLendemain(contexte());
      await ouvrirLaConversation(tester, magasin);

      await toucher(tester, find.text(PocAssistantTextes.ecrireConseiller));

      expect(magasin.liens, [HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation)]);
    });
  });

  group('l’onglet Lumo', () {
    Finder dansLEnTete(Finder cible) => find.descendant(of: find.byType(PocLumoEnTete), matching: cible);

    testEcran('l’en-tête : « Lumo », son tag IA et les réglages', (tester) async {
      assistant.accepterIntro();
      await afficher(tester, _Magasin(etat()), const PocLumoPage(), pleinePage: true);
      await tester.pump();

      expect(tester.getSize(find.byType(PocLumoEnTete)).height, 56);
      expect(dansLEnTete(find.text(PocAssistantTextes.lumo)), findsOneWidget);
      expect(dansLEnTete(find.text(PocAssistantTextes.badgeIa)), findsOneWidget);
      expect(find.byType(PocLumoDemarrage), findsNothing);
      expect(find.text(PocAssistantTextes.salutTitre(prenom)), findsOneWidget);
      // Tant que le bonjour est seul, il n'y a pas de conversation à recommencer.
      expect(find.byTooltip(PocAssistantTextes.nouvelleConversation), findsNothing);

      await tester.tap(find.byTooltip(PocAssistantTextes.reglagesA11y));
      await tester.pumpAndSettle();

      expect(find.byType(PocAssistantReglagesPage), findsOneWidget);
      expect(find.text(PocAssistantTextes.reglagesChapo), findsOneWidget);
    });

    testEcran('à la première ouverture, la présentation passe devant l’onglet ; le retour du téléphone la ferme', (
      tester,
    ) async {
      await afficher(tester, _Magasin(etat()), const PocLumoPage(), pleinePage: true);
      await tester.pumpAndSettle();

      expect(find.byType(PocLumoDemarrage), findsOneWidget);
      // Les réglages restent dans l'en-tête, derrière la fenêtre.
      expect(find.byTooltip(PocAssistantTextes.reglagesA11y), findsOneWidget);

      // Fermée sans toucher « C’est parti » : elle est vue quand même, et ne reviendra pas.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(PocLumoDemarrage), findsNothing);
      expect(assistant.introVue, isTrue);
    });

    testEcran('« Nouvelle conversation » apparaît avec le premier échange, et demande une confirmation', (
      tester,
    ) async {
      assistant.accepterIntro();
      await afficher(tester, _Magasin(etat()), const PocLumoPage(), pleinePage: true);
      await tester.pump();
      await demander(tester, 'Merci');

      await tester.tap(find.byTooltip(PocAssistantTextes.nouvelleConversation));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.nouvelleConversationTitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.nouvelleConversationTexte), findsOneWidget);

      // « Annuler » : rien n'est effacé.
      await tester.tap(find.text(Strings.cancelLabel));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.merci), findsOneWidget);

      await tester.tap(find.byTooltip(PocAssistantTextes.nouvelleConversation));
      await tester.pumpAndSettle();
      await tester.tap(find.text(PocAssistantTextes.nouvelleConversationConfirmer));
      await tester.pumpAndSettle();

      // Le fil est vidé, et Lumo accueille de nouveau le jeune.
      expect(find.text(PocAssistantTextes.merci), findsNothing);
      expect(find.byType(LumoPourToi), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.nouvelleConversation), findsNothing);
    });

    testEcran('A11y : l’en-tête est le titre de la page, lu avec son tag « Lumo IA »', (tester) async {
      final semantics = tester.ensureSemantics();
      assistant.accepterIntro();
      await afficher(tester, _Magasin(etat()), const PocLumoPage(), pleinePage: true);
      await tester.pump();

      final titre = tester.getSemantics(find.bySemanticsLabel('Lumo IA'));

      expect(titre.headingLevel, 1);
      semantics.dispose();
    });

    testEcran('« Écrire à mon conseiller » ouvre l’onglet Messages', (tester) async {
      final magasin = _Magasin(etat());
      assistant.accepterIntro();
      await afficher(tester, magasin, const PocLumoPage(), pleinePage: true);
      await tester.pump();
      await demander(tester, 'zzz');
      expect(find.text(PocAssistantTextes.rien), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.ecrireConseiller));

      expect(magasin.liens, [HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation)]);
    });
  });

  group('l’accueil', () {
    final mot = PocAssistantTextes.tuileCandidature(candidature.entreprise, candidature.jours);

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

    testEcran('hors démo, rien n’est ajouté', (tester) async {
      activerLesRappels();
      assistant.passerAuLendemain(contexte());

      await afficher(tester, _Magasin(etat(modeDemo: false)), const PocAssistantAccueil());

      expect(find.byType(PocAssistantTuileRendezVous), findsNothing);
      expect(find.byType(PocLumoTuileRappel), findsNothing);
      expect(find.text(PocAssistantTextes.tuileRappel), findsNothing);
    });

    testEcran('en démo, sans rappel : le rendez-vous seul, Lumo ne dit rien sur l’accueil', (tester) async {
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
      expect(find.text(PocAssistantTextes.tuileRappel), findsNothing);
      expect(tester.getSize(find.byType(PocLumoTuileRappel)).height, 0);
    });

    testEcran('Mission Locale : le rendez-vous est à la Mission Locale', (tester) async {
      await afficher(tester, _Magasin(etat(missionLocale: true)), const PocAssistantAccueil());

      expect(find.text(PocAssistantTextes.rdvLieu(PocAssistantTextes.rdvMissionLocale)), findsOneWidget);
    });

    testEcran('le rendez-vous mène à l’agenda', (tester) async {
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, const PocAssistantAccueil());

      await tester.tap(find.byType(PocAssistantTuileRendezVous));
      await tester.pump();

      expect(magasin.liens, [HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation)]);
    });

    testEcran('un rappel attend (maquette R1) : la tuile « Un rappel de Lumo », sous le rendez-vous', (tester) async {
      activerLesRappels();
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, const PocAssistantAccueil());
      expect(find.text(PocAssistantTextes.tuileRappel), findsNothing);

      assistant.passerAuLendemain(contexte());
      await tester.pump();

      expect(find.text(PocAssistantTextes.tuileRappel), findsOneWidget);
      expect(find.text(mot), findsOneWidget);
      // Juste sous le rendez-vous, à 8 px.
      expect(
        tester.getTopLeft(find.text(PocAssistantTextes.tuileRappel)).dy,
        greaterThan(tester.getBottomLeft(find.byType(PocAssistantTuileRendezVous)).dy + 8),
      );
      expect(
        tester.getTopLeft(find.byType(PocLumoTuileRappel)).dy,
        tester.getBottomLeft(find.byType(PocAssistantTuileRendezVous)).dy,
      );

      await tester.tap(find.text(PocAssistantTextes.tuileRappel));
      await tester.pump();

      expect(magasin.liens, [HandleDeepLinkAction(PocAssistantDeepLink(), DeepLinkOrigin.inAppNavigation)]);
    });

    testEcran('le rappel lu dans Lumo, ou les rappels coupés : la tuile s’en va', (tester) async {
      activerLesRappels();
      await afficher(tester, _Magasin(etat()), const PocAssistantAccueil());
      assistant.passerAuLendemain(contexte());
      await tester.pump();
      expect(find.text(PocAssistantTextes.tuileRappel), findsOneWidget);

      // Le jeune ouvre Lumo : le rappel s'écrit dans la conversation.
      assistant.ouvrir(contexte());
      await tester.pump();

      expect(find.text(PocAssistantTextes.tuileRappel), findsNothing);

      // Le surlendemain, un autre rappel ; le jeune coupe les rappels dans les réglages.
      assistant.passerAuLendemain(contexte());
      await tester.pump();
      expect(find.text(PocAssistantTextes.tuileRappel), findsOneWidget);

      assistant.reglerRappelsAccueil(false);
      await tester.pump();

      expect(find.text(PocAssistantTextes.tuileRappel), findsNothing);
    });

    testEcran('A11y : la tuile est un seul bouton, qui dit le rappel et où il mène', (tester) async {
      final semantics = tester.ensureSemantics();
      activerLesRappels();
      assistant.passerAuLendemain(contexte());
      await afficher(tester, _Magasin(etat()), const PocAssistantAccueil());

      expect(
        tester.getSemantics(find.bySemanticsLabel(PocAssistantTextes.tuileRappelA11y(mot))),
        isSemantics(label: PocAssistantTextes.tuileRappelA11y(mot), isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });
  });

  group('la notification du lendemain, imitée dans l’app', () {
    final titre = PocAssistantTextes.notificationCandidatureTitre(candidature.entreprise);
    final corps = PocAssistantTextes.notificationCandidatureCorps(candidature.jours);
    final mot = PocAssistantTextes.tuileCandidature(candidature.entreprise, candidature.jours);
    const ecran = PocAssistantNotificationHote(child: Center(child: Text('accueil')));

    /// Elle se prépare au-dessus de l'écran, puis glisse en place.
    Future<void> attendreLaNotification(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpAndSettle();
    }

    testEcran('hors démo, l’écran est rendu tel quel', (tester) async {
      activerLesRappels(notification: true);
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

    testEcran('elle arrive par le haut, puis repart seule', (tester) async {
      activerLesRappels(notification: true);
      await afficher(tester, _Magasin(etat()), ecran);
      expect(find.text(titre), findsNothing);

      assistant.passerAuLendemain(contexte());
      await attendreLaNotification(tester);

      expect(find.text('accueil'), findsOneWidget);
      expect(find.text(titre).hitTestable(), findsOneWidget);
      expect(find.text(corps).hitTestable(), findsOneWidget);
      expect(
        find.text('${PocAssistantTextes.notificationMarque} · ${PocAssistantTextes.notificationMaintenant}'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(titre).hitTestable(), findsNothing);
      expect(assistant.notification, isNull);
      // Seule la notification est partie : la tuile de l'accueil garde le rappel.
      expect(assistant.motAccueil, mot);
    });

    testEcran('revenu sur l’accueil après « Passer au lendemain », le jeune la voit arriver', (tester) async {
      activerLesRappels(notification: true);
      assistant.passerAuLendemain(contexte());

      await afficher(tester, _Magasin(etat()), ecran);
      await attendreLaNotification(tester);

      expect(find.text(titre).hitTestable(), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });

    testEcran('la toucher ouvre Lumo', (tester) async {
      activerLesRappels(notification: true);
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
    });

    testEcran('un geste vers le haut l’écarte', (tester) async {
      activerLesRappels(notification: true);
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
    });

    testEcran('sans les rappels par notification, elle n’arrive pas', (tester) async {
      activerLesRappels();
      await afficher(tester, _Magasin(etat()), ecran);

      assistant.passerAuLendemain(contexte());
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(titre), findsNothing);
      expect(assistant.motAccueil, mot);
    });
  });

  group('les réglages de Lumo', () {
    Future<_Magasin> ouvrirLesReglages(WidgetTester tester) async {
      final magasin = _Magasin(etat());
      await afficher(tester, magasin, const PocAssistantReglagesPage(), pleinePage: true);
      await tester.pump(const Duration(milliseconds: 150));
      return magasin;
    }

    testEcran('les rappels sont coupés au départ ; chacun s’active d’un toucher', (tester) async {
      await ouvrirLesReglages(tester);
      expect(find.text(PocAssistantTextes.reglagesTitre), findsOneWidget);
      expect(assistant.rappelsAccueil, isFalse);
      expect(assistant.rappelsNotification, isFalse);

      await toucher(tester, find.text(PocAssistantTextes.reglagesAccueil));

      expect(assistant.rappelsAccueil, isTrue);
      expect(assistant.rappelsNotification, isFalse);

      await toucher(tester, find.text(PocAssistantTextes.reglagesNotification));

      expect(assistant.rappelsNotification, isTrue);

      await toucher(tester, find.text(PocAssistantTextes.reglagesAccueil));

      expect(assistant.rappelsAccueil, isFalse);
    });

    testEcran('la fréquence des rappels : deux fois par semaine au plus, ou une seule', (tester) async {
      await ouvrirLesReglages(tester);
      expect(find.text(PocAssistantTextes.reglagesFrequence), findsOneWidget);
      expect(find.text(PocAssistantTextes.reglagesFrequenceAide), findsOneWidget);
      expect(assistant.rappelsParSemaine, 2);

      await toucher(tester, find.text(PocAssistantTextes.reglagesFrequenceChoix(1)));

      expect(assistant.rappelsParSemaine, 1);

      await toucher(tester, find.text(PocAssistantTextes.reglagesFrequenceChoix(2)));

      expect(assistant.rappelsParSemaine, 2);
    });

    testEcran('« Ce que fait Lumo » rouvre sa présentation', (tester) async {
      await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.reglagesCeQuIlFait));
      await tester.pumpAndSettle();

      expect(find.byType(PocLumoDemarrage), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoSalut), findsOneWidget);
      expect(find.text(PocAssistantTextes.lumoGardeTexte), findsOneWidget);

      await tester.tap(find.text(PocAssistantTextes.introCestParti));
      await tester.pumpAndSettle();

      expect(find.byType(PocLumoDemarrage), findsNothing);
      expect(find.byType(PocAssistantReglagesPage), findsOneWidget);
    });

    testEcran('« Comment mes données sont utilisées » ouvre l’explication', (tester) async {
      await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.donneesTitre));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.donneesMessages), findsOneWidget);
      expect(find.text(PocAssistantTextes.donneesEffacer), findsOneWidget);
    });

    testEcran('effacer la conversation demande une confirmation', (tester) async {
      activerLesRappels();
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
    });

    testEcran('« Passer au lendemain », rappels activés : retour à l’accueil, où le rappel attend', (tester) async {
      activerLesRappels();
      final magasin = await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.demoLendemain));

      expect(assistant.jour, 1);
      expect(
        assistant.motAccueil,
        PocAssistantTextes.tuileCandidature(candidature.entreprise, candidature.jours),
      );
      expect(magasin.liens, [HandleDeepLinkAction(PocAccueilDeepLink(), DeepLinkOrigin.inAppNavigation)]);
      expect(find.text(PocAssistantTextes.demoLendemainRappelsCoupes), findsNothing);
    });

    testEcran('« Passer au lendemain », rappels coupés : le jeune reste sur la page, qui dit pourquoi', (
      tester,
    ) async {
      final magasin = await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.demoLendemain));

      expect(assistant.jour, 1);
      expect(find.text(PocAssistantTextes.demoLendemainRappelsCoupes), findsOneWidget);
      expect(magasin.liens, isEmpty);
    });

    testEcran('« Passer au lendemain » au-delà de la fréquence choisie : la page le dit', (tester) async {
      activerLesRappels();
      assistant.reglerRappelsParSemaine(1);
      final magasin = await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.demoLendemain));
      expect(magasin.liens, hasLength(1));
      // Le jeune lit ce rappel dans Lumo, puis revient aux réglages. Un bouton ignore un second appui trop rapproché.
      assistant.ouvrir(contexte());
      await tester.pump(const Duration(milliseconds: 600));

      await toucher(tester, find.text(PocAssistantTextes.demoLendemain));

      expect(assistant.jour, 2);
      expect(find.text(PocAssistantTextes.demoLendemainLimite(1)), findsOneWidget);
      expect(magasin.liens, hasLength(1));
    });

    testEcran('« Simuler une panne » prépare la prochaine demande', (tester) async {
      await ouvrirLesReglages(tester);

      await toucher(tester, find.text(PocAssistantTextes.demoPanne));

      expect(assistant.panneSimulee, isTrue);
    });
  });
}
