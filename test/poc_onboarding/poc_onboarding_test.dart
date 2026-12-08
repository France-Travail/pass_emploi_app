import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_accueil_body.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/pages/login_page.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_page.dart';
import 'package:pass_emploi_app/poc_onboarding/benefices.dart';
import 'package:pass_emploi_app/poc_onboarding/chargement_et_pret.dart';
import 'package:pass_emploi_app/poc_onboarding/comment_ca_marche.dart';
import 'package:pass_emploi_app/poc_onboarding/estimation_suggestions.dart';
import 'package:pass_emploi_app/poc_onboarding/objectif_choisi.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_request_mapper.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

import '../doubles/fixtures.dart';
import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

ActionPlanAction _action(String id, {bool done = false}) {
  return ActionPlanAction(id: id, label: 'Action $id', kind: ActionPlanActionKind.advice, done: done);
}

ActionPlanObjective _objectif(String id, String theme, List<ActionPlanAction> actions) {
  return ActionPlanObjective(id: id, title: 'Objectif $id', theme: theme, actions: actions);
}

/// Un plan dans l'ordre du questionnaire : 2 objectifs, puis 3 freins.
ActionPlan _planAvec({bool aFaite = false, bool bFaite = false}) {
  return ActionPlan(
    id: 'plan',
    greeting: '',
    objectives: [
      _objectif('1', 'DECOUVRIR_METIERS', [_action('a', done: aFaite), _action('b', done: bFaite)]),
      _objectif('2', 'ENGAGER', [_action('c')]),
      _objectif('3', 'PAS_DE_PERMIS', [_action('d')]),
      _objectif('4', 'FIN_DE_MOIS', [_action('e'), _action('f')]),
      _objectif('5', 'SANTE', [_action('g')]),
    ],
  );
}

final _plan = _planAvec();
final _planAvecUneCoche = _planAvec(aFaite: true);

const _lille = QuestionnaireCommune(code: '59350', nom: 'Lille');
const _lyon = QuestionnaireCommune(code: '69381', nom: 'Lyon 1er Arrondissement');
const _montDeMarsan = QuestionnaireCommune(code: '40192', nom: 'Mont-de-Marsan');
const _saintDenisDeLaReunion = QuestionnaireCommune(code: '97411', nom: 'Saint-Denis');

final _maintenant = DateTime(2026, 12, 8);

PocProfilSuggestions _profil({
  PocStructure structure = PocStructure.invite,
  QuestionnaireSituation? situation = QuestionnaireSituation.autre,
  int? age = 20,
  QuestionnaireCommune? habitation = _lille,
  QuestionnaireCommune? recherche,
  bool modeDemo = false,
}) {
  return PocProfilSuggestions(
    structure: structure,
    situation: situation,
    // Né un 15 janvier : le 8 décembre, l'anniversaire est passé.
    dateNaissance: age == null ? null : DateTime(_maintenant.year - age, 1, 15),
    communeRecherche: recherche,
    communeHabitation: habitation,
    modeDemo: modeDemo,
  );
}

int _compter(
  PocProfilSuggestions profil, {
  Set<QuestionnaireObjectif> objectifs = const {},
  Set<QuestionnaireFrein> freins = const {},
}) {
  return estimerNombreDeSuggestions(objectifs: objectifs, freins: freins, profil: profil, maintenant: _maintenant);
}

Future<void> _pumpPlan(WidgetTester tester, ActionPlan plan, {double espaceAuDessus = 0}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    StoreProvider<AppState>(
      store: Store<AppState>((state, action) => state, initialState: givenState()),
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: espaceAuDessus),
                InviteActionPlanSection(plan: plan, onToggleDone: (_) {}, onDelete: (_) {}, onFeedback: (_) {}),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<StoreSpy> _pump(WidgetTester tester, Widget page, {AppState? state}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final store = StoreSpy.withState(state ?? AppState.initialState());
  await tester.pumpWidget(
    StoreProvider<AppState>(
      store: store,
      child: MaterialApp(home: page),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

void _expectDeHautEnBas(WidgetTester tester, List<String> textes) {
  final hauteurs = [for (final texte in textes) tester.getTopLeft(find.text(texte)).dy];
  for (var i = 1; i < hauteurs.length; i++) {
    expect(hauteurs[i], greaterThan(hauteurs[i - 1]), reason: '« ${textes[i]} » après « ${textes[i - 1]} »');
  }
}

/// Le plan rechargé, comme après une coche.
class _NouveauPlan {
  const _NouveauPlan(this.plan);

  final ActionPlan plan;
}

void main() {
  // Le plan de la démo est lu dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('nombre de suggestions du bouton « Continuer » : jamais plus que le plan', () {
    test('rien sans objectif ni frein, ni sans situation', () {
      expect(_compter(_profil()), 0);
      expect(_compter(_profil(), freins: {QuestionnaireFrein.rienNeMeBloque}), 0);
      expect(_compter(_profil(situation: null), objectifs: {QuestionnaireObjectif.orienter}), 0);
    });

    test('compte comme l’API : un invité de 20 ans, « Autre situation », à Lille', () {
      expect(_compter(_profil(), objectifs: {QuestionnaireObjectif.orienter}), 20);
      expect(_compter(_profil(), objectifs: {QuestionnaireObjectif.decouvrirMetiers}), 12);
      expect(_compter(_profil(), freins: {QuestionnaireFrein.pasDeLogement}), 9);
      expect(
        _compter(
          _profil(),
          objectifs: {QuestionnaireObjectif.orienter, QuestionnaireObjectif.decouvrirMetiers},
          freins: {QuestionnaireFrein.pasDeLogement},
        ),
        41,
      );
    });

    test('retire ce que la structure, la situation et l’âge excluent', () {
      expect(_compter(_profil(structure: PocStructure.franceTravail), objectifs: {QuestionnaireObjectif.orienter}), 19);
      expect(
        _compter(_profil(situation: QuestionnaireSituation.lycee), objectifs: {QuestionnaireObjectif.orienter}),
        22,
      );
      expect(_compter(_profil(age: 15), objectifs: {QuestionnaireObjectif.orienter}), 19);
      final collegienDe17AnsALyon = _profil(
        structure: PocStructure.missionLocale,
        situation: QuestionnaireSituation.college,
        age: 17,
        habitation: _lyon,
      );
      expect(_compter(collegienDe17AnsALyon, objectifs: {QuestionnaireObjectif.orienter}), 11);
      expect(
        _compter(collegienDe17AnsALyon, freins: {QuestionnaireFrein.pasDeLogement, QuestionnaireFrein.handicap}),
        0,
      );
    });

    test('l’âge se compte en années révolues, comme l’API', () {
      PocProfilSuggestions etudiantNeLe(DateTime naissance) => PocProfilSuggestions(
        structure: PocStructure.franceTravail,
        situation: QuestionnaireSituation.etudesSuperieures,
        dateNaissance: naissance,
        communeRecherche: null,
        communeHabitation: _montDeMarsan,
      );

      // Une suggestion « Fin de mois difficile » est réservée aux 30 ans au plus, dans les Landes.
      expect(_compter(etudiantNeLe(DateTime(1995, 12, 9)), freins: {QuestionnaireFrein.finDeMois}), 6);
      expect(_compter(etudiantNeLe(DateTime(1995, 12, 8)), freins: {QuestionnaireFrein.finDeMois}), 5);
    });

    test('une suggestion réservée à des départements ne compte que là, jamais sans commune', () {
      PocProfilSuggestions etudiant({
        int? age = 22,
        QuestionnaireCommune? habitation,
        QuestionnaireCommune? recherche,
      }) {
        return _profil(
          structure: PocStructure.franceTravail,
          situation: QuestionnaireSituation.etudesSuperieures,
          age: age,
          habitation: habitation,
          recherche: recherche,
        );
      }

      const finDeMois = {QuestionnaireFrein.finDeMois};
      expect(_compter(etudiant(habitation: _montDeMarsan), freins: finDeMois), 6);
      expect(_compter(etudiant(habitation: _lille), freins: finDeMois), 5);
      expect(_compter(etudiant(), freins: finDeMois), 5);
      expect(_compter(etudiant(age: null, habitation: _montDeMarsan), freins: finDeMois), 6);
      expect(_compter(etudiant(age: 36, habitation: _montDeMarsan), freins: finDeMois), 4);
      // La ville où le jeune cherche passe avant celle où il habite, comme pour l'API.
      expect(
        _compter(
          etudiant(habitation: _lille, recherche: _montDeMarsan),
          freins: finDeMois,
        ),
        6,
      );
      expect(
        _compter(
          etudiant(habitation: _montDeMarsan, recherche: _lille),
          freins: finDeMois,
        ),
        5,
      );
      // Outre-mer : 3 chiffres pour le département (974).
      expect(_compter(_profil(habitation: _saintDenisDeLaReunion), objectifs: {QuestionnaireObjectif.accompagne}), 12);
      expect(_compter(_profil(habitation: _lille), objectifs: {QuestionnaireObjectif.accompagne}), 11);
    });

    test('« Rien ne me bloque » remplace les autres freins, comme dans la demande à l’API', () {
      expect(
        _compter(_profil(), freins: {QuestionnaireFrein.rienNeMeBloque, QuestionnaireFrein.pasDeLogement}),
        0,
      );
    });

    test('les thèmes comptés sont ceux que l’app envoie à l’API', () {
      const mapper = ActionPlanRequestMapper();
      for (final objectif in QuestionnaireObjectif.values) {
        final requete = mapper.toRequest(
          OnboardingQuestionnaireAnswers(situation: QuestionnaireSituation.autre, objectifs: {objectif}),
        );
        expect(requete['goals'], [objectif.pocTheme]);
      }
      for (final frein in QuestionnaireFrein.values) {
        final requete = mapper.toRequest(
          OnboardingQuestionnaireAnswers(situation: QuestionnaireSituation.autre, freins: {frein}),
        );
        expect(requete['obstacles'], [frein.pocTheme]);
      }
    });

    test('en démo, ce sont les nombres du plan de la démo, quelles que soient les réponses', () async {
      final demo = ModeDemoPlanAction.instance..start(missionLocale: false);
      final planDeLaDemo = ActionPlan.fromApiJson(await demo.planJson());
      final profil = _profil(modeDemo: true, situation: null, age: null, habitation: null);

      for (final objectif in planDeLaDemo.objectives) {
        final objectifs = {...QuestionnaireObjectif.values.where((o) => o.pocTheme == objectif.theme)};
        final freins = {...QuestionnaireFrein.values.where((f) => f.pocTheme == objectif.theme)};
        expect(objectifs.length + freins.length, 1, reason: objectif.theme);
        expect(
          _compter(profil, objectifs: objectifs, freins: freins),
          objectif.totalCount,
          reason: objectif.theme,
        );
      }
      expect(
        _compter(
          profil,
          objectifs: {QuestionnaireObjectif.decouvrirMetiers, QuestionnaireObjectif.engager},
          freins: {QuestionnaireFrein.pasDePermis, QuestionnaireFrein.finDeMois, QuestionnaireFrein.sante},
        ),
        25,
      );
      expect(_compter(profil, objectifs: {QuestionnaireObjectif.orienter}), 0);
    });

    test('accorde le texte au singulier', () {
      expect(PocOnboardingTextes.continuerAvecSuggestions(1), 'Continuer · 1 suggestion');
      expect(PocOnboardingTextes.continuerAvecSuggestions(17), 'Continuer · 17 suggestions');
      expect(PocOnboardingTextes.compteur(1), '1 suggestion trouvée pour toi');
      expect(PocOnboardingTextes.pretObjectif(1), 'Objectif · 1 suggestion');
      expect(PocOnboardingTextes.pretFrein(3), 'Frein · 3 suggestions');
    });
  });

  group('questionnaire (maquette 420:2046)', () {
    AppState questionnaireDeLInvite(OnboardingQuestionnaireAnswers reponses) {
      return AppState.initialState().copyWith(
        loginState: LoginSuccessState(mockUser(loginMode: LoginMode.INVITE)),
        onboardingQuestionnaireState: OnboardingQuestionnaireSuccessState(
          finished: false,
          resumedFromApp: false,
          answers: reponses,
        ),
      );
    }

    testWidgets('les objectifs cochés mettent leur nombre de suggestions dans « Continuer »', (tester) async {
      await _pump(
        tester,
        const OnboardingQuestionnairePage(),
        state: questionnaireDeLInvite(
          OnboardingQuestionnaireAnswers(
            prenom: 'Léa',
            dateNaissance: DateTime(2006, 1, 15),
            habitation: _lille,
            situation: QuestionnaireSituation.autre,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(PocOnboardingTextes.questionnaireObligatoire.toUpperCase()), findsOneWidget);
      expect(find.text(Strings.onboardingQuestionnaireContinue), findsOneWidget);

      await tester.tap(find.text(QuestionnaireObjectif.orienter.label));
      await tester.pumpAndSettle();
      expect(find.text(PocOnboardingTextes.continuerAvecSuggestions(20)), findsOneWidget);

      await tester.tap(find.text(QuestionnaireObjectif.decouvrirMetiers.label));
      await tester.pumpAndSettle();
      expect(find.text(PocOnboardingTextes.continuerAvecSuggestions(32)), findsOneWidget);
    });

    testWidgets('l’étape de la situation est elle aussi « Obligatoire pour tes suggestions »', (tester) async {
      await _pump(
        tester,
        const OnboardingQuestionnairePage(),
        state: questionnaireDeLInvite(
          OnboardingQuestionnaireAnswers(prenom: 'Léa', dateNaissance: DateTime(2006, 1, 15), habitation: _lille),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(QuestionnaireSituation.autre.label), findsOneWidget);
      expect(find.text(PocOnboardingTextes.questionnaireObligatoire.toUpperCase()), findsOneWidget);
    });
  });

  group('« C’est prêt » : par quoi tu commences ? (maquette 420:2270)', () {
    final libellesDuPlan = [
      QuestionnaireObjectif.decouvrirMetiers.label,
      QuestionnaireObjectif.engager.label,
      QuestionnaireFrein.pasDePermis.label,
      QuestionnaireFrein.finDeMois.label,
      QuestionnaireFrein.sante.label,
    ];

    testWidgets('tous les objectifs et freins cochés, dans l’ordre du plan, avec leur nombre de suggestions', (
      tester,
    ) async {
      await _pump(
        tester,
        Scaffold(
          body: PocSuggestionsPretes(plan: _plan, prenom: 'Léa', onCommencer: (_) {}),
        ),
      );

      _expectDeHautEnBas(tester, libellesDuPlan);
      expect(find.text(PocOnboardingTextes.pretObjectif(2)), findsOneWidget);
      expect(find.text(PocOnboardingTextes.pretObjectif(1)), findsOneWidget);
      expect(find.text(PocOnboardingTextes.pretFrein(1)), findsNWidgets(2));
      expect(find.text(PocOnboardingTextes.pretFrein(2)), findsOneWidget);
      expect(find.text(PocOnboardingTextes.pretTexte(avecObjectifs: true, avecFreins: true)), findsOneWidget);
      expect(find.text('Action a'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('le premier est choisi d’avance ; « Commencer par cet objectif » rend celui qui est choisi', (
      tester,
    ) async {
      final choisis = <String?>[];
      await _pump(
        tester,
        Scaffold(
          body: PocSuggestionsPretes(plan: _plan, prenom: null, onCommencer: choisis.add),
        ),
      );

      await tester.tap(find.text(PocOnboardingTextes.pretCommencer));
      await tester.pumpAndSettle();
      final finDeMois = find.text(QuestionnaireFrein.finDeMois.label);
      await tester.ensureVisible(finDeMois);
      await tester.pumpAndSettle();
      await tester.tap(finDeMois);
      await tester.pumpAndSettle();
      await tester.tap(find.text(PocOnboardingTextes.pretCommencer));
      await tester.pump(const Duration(seconds: 2));

      expect(choisis, ['1', '4']);
    });

    testWidgets('sans suggestion, rien à choisir ; un objectif hors questionnaire garde son titre', (tester) async {
      String? choisi;
      final plan = ActionPlan(
        id: 'plan',
        greeting: '',
        objectives: [
          _objectif('1', 'NUMERIQUE', []),
          _objectif('2', 'THEME_HORS_QUESTIONNAIRE', [_action('a')]),
          _objectif('3', 'PAS_DE_PERMIS', [_action('b')]),
        ],
      );
      await _pump(
        tester,
        Scaffold(
          body: PocSuggestionsPretes(plan: plan, prenom: 'Léa', onCommencer: (id) => choisi = id),
        ),
      );

      expect(find.text(QuestionnaireFrein.numerique.label), findsNothing);
      expect(find.text('Objectif 2'), findsOneWidget);
      expect(find.text(PocOnboardingTextes.pretObjectif(1)), findsOneWidget);
      expect(find.text(PocOnboardingTextes.pretFrein(1)), findsOneWidget);

      await tester.tap(find.text(PocOnboardingTextes.pretCommencer));
      await tester.pump(const Duration(seconds: 2));
      expect(choisi, '2');
    });

    test('le texte dit ce qui a été coché', () {
      expect(
        PocOnboardingTextes.pretTexte(avecObjectifs: true, avecFreins: false),
        'Tes suggestions sont prêtes pour chacun de tes objectifs.',
      );
      expect(
        PocOnboardingTextes.pretTexte(avecObjectifs: false, avecFreins: true),
        'Tes suggestions sont prêtes pour chacun de tes freins.',
      );
    });
  });

  group('accueil : l’objectif choisi s’ouvre à sa place (maquette 420:2336)', () {
    final choisi = PocObjectifChoisi.instance;
    setUp(choisi.reinitialiser);
    tearDown(choisi.reinitialiser);

    testWidgets('les autres restent fermés et l’ordre du plan ne change pas', (tester) async {
      choisi.choisir('4');
      await _pumpPlan(tester, _plan);

      expect(find.text('Action e').hitTestable(), findsOneWidget);
      expect(find.text('Action f').hitTestable(), findsOneWidget);
      expect(find.text('Action b').hitTestable(), findsNothing);
      expect(find.text('Action d').hitTestable(), findsNothing);
      expect(find.text('Action g').hitTestable(), findsNothing);
      _expectDeHautEnBas(tester, ['Objectif 1', 'Objectif 2', 'Objectif 3', 'Objectif 4', 'Objectif 5']);
    });

    testWidgets('une seule fois : un nouvel accueil le laisse fermé', (tester) async {
      choisi.choisir('4');
      await _pumpPlan(tester, _plan);
      await tester.pumpWidget(const SizedBox());

      await _pumpPlan(tester, _plan);

      expect(find.text('Action e').hitTestable(), findsNothing);
    });

    testWidgets('sans choix, tout reste fermé', (tester) async {
      choisi.choisir(null);
      await _pumpPlan(tester, _plan);

      for (final action in ['a', 'c', 'd', 'e', 'g']) {
        expect(find.text('Action $action').hitTestable(), findsNothing);
      }
    });

    testWidgets('plus bas dans l’accueil, l’écran défile jusqu’à lui', (tester) async {
      choisi.choisir('5');
      await _pumpPlan(tester, _plan, espaceAuDessus: 1200);

      expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels, greaterThan(0));
      expect(find.text('Objectif 5').hitTestable(), findsOneWidget);
      expect(find.text('Action g').hitTestable(), findsOneWidget);
    });
  });

  group('« Comment ça marche ? » (maquette 420:2515)', () {
    final commentCaMarche = PocCommentCaMarche.instance;
    late FlutterSecureStorageSpy stockage;

    setUp(() {
      commentCaMarche.reinitialiser();
      stockage = FlutterSecureStorageSpy(delay: Duration.zero);
      commentCaMarche.utiliser(stockage);
      ModeDemoPlanAction.instance.start(missionLocale: false);
    });
    tearDown(commentCaMarche.reinitialiser);

    Future<Store<AppState>> afficherLAccueil(WidgetTester tester, AppState etat, ActionPlan plan) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final store = Store<AppState>(
        (state, action) =>
            action is _NouveauPlan ? state.copyWith(actionPlanState: ActionPlanSuccessState(action.plan)) : state,
        initialState: etat.copyWith(actionPlanState: ActionPlanSuccessState(plan)),
      );
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: MaterialApp(home: Scaffold(body: InviteAccueilBody())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      return store;
    }

    final titre = find.text(PocOnboardingTextes.commentCaMarcheTitre);

    test('reste caché tant que le téléphone n’est pas lu, puis s’affiche', () async {
      final lecture = commentCaMarche.ouvrirSession(jeune: 'jeune-1', demo: false);
      expect(commentCaMarche.visible, isFalse);

      await lecture;
      expect(commentCaMarche.visible, isTrue);
    });

    test('caché pour un jeune, il le reste après un redémarrage ; un autre jeune le voit', () async {
      await commentCaMarche.ouvrirSession(jeune: 'jeune-1', demo: false);
      commentCaMarche.masquer();
      await Future<void>.delayed(Duration.zero);

      commentCaMarche
        ..reinitialiser()
        ..utiliser(stockage);
      await commentCaMarche.ouvrirSession(jeune: 'jeune-1', demo: false);
      expect(commentCaMarche.visible, isFalse);

      await commentCaMarche.ouvrirSession(jeune: 'jeune-2', demo: false);
      expect(commentCaMarche.visible, isTrue);
    });

    test('en démo, rien n’est écrit sur le téléphone et il revient à chaque entrée en démo', () async {
      commentCaMarche.demarrerDemo();
      commentCaMarche.masquer();
      await commentCaMarche.ouvrirSession(jeune: 'demo', demo: true);
      await Future<void>.delayed(Duration.zero);

      expect(commentCaMarche.visible, isFalse);
      expect(await stockage.readAll(), isEmpty);

      commentCaMarche.demarrerDemo();
      expect(commentCaMarche.visible, isTrue);
    });

    for (final (profil, etat, avecConseiller) in [
      ('invité', givenState().loggedInUser(loginMode: LoginMode.INVITE), false),
      (
        'espace candidat',
        givenState().loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat),
        false,
      ),
      (
        'Avenir Pro',
        givenState().loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.avenirPro),
        false,
      ),
      ('France Travail CEJ', givenState().loggedInPoleEmploiUser(), true),
      ('Mission Locale', givenState().loggedInMiloUser(), true),
    ]) {
      testWidgets('$profil : ${avecConseiller ? 4 : 3} lignes, juste avant le plan', (tester) async {
        await afficherLAccueil(tester, etat, _plan);

        final lignes = avecConseiller
            ? PocOnboardingTextes.commentCaMarcheAvecConseiller
            : PocOnboardingTextes.commentCaMarcheSansConseiller;
        for (final (_, ligne) in lignes) {
          expect(find.text(ligne), findsOneWidget);
        }
        expect(find.text('Ton conseiller en est informé.'), avecConseiller ? findsOneWidget : findsNothing);
        expect(find.text('Tu vois tes progrès sur chaque objectif.'), avecConseiller ? findsNothing : findsOneWidget);
        _expectDeHautEnBas(tester, [
          Strings.inviteAccueilPlanTitle,
          PocOnboardingTextes.commentCaMarcheTitre,
          'Objectif 1',
        ]);
      });
    }

    testWidgets('✕ le ferme pour de bon, même après un redémarrage', (tester) async {
      final invite = givenState().loggedInUser(loginMode: LoginMode.INVITE);
      await afficherLAccueil(tester, invite, _plan);

      await tester.tap(find.byTooltip(PocOnboardingTextes.commentCaMarcheFermerA11y));
      await tester.pumpAndSettle();
      expect(titre, findsNothing);
      expect(await stockage.readAll(), isNotEmpty);

      await tester.pumpWidget(const SizedBox());
      commentCaMarche
        ..reinitialiser()
        ..utiliser(stockage);
      await afficherLAccueil(tester, invite, _plan);
      expect(titre, findsNothing);
    });

    testWidgets('la première coche le cache pour de bon, même décochée ensuite', (tester) async {
      final store = await afficherLAccueil(tester, givenState().loggedInPoleEmploiUser(), _plan);
      expect(titre, findsOneWidget);

      store.dispatch(_NouveauPlan(_planAvecUneCoche));
      await tester.pumpAndSettle();
      expect(titre, findsNothing);
      expect(await stockage.readAll(), isNotEmpty);

      store.dispatch(_NouveauPlan(_plan));
      await tester.pumpAndSettle();
      expect(titre, findsNothing);
    });

    testWidgets('démo : montré malgré les tâches déjà faites de la démo, caché à la première coche du jeune', (
      tester,
    ) async {
      final store = await afficherLAccueil(
        tester,
        givenState().loggedInPoleEmploiUser().withDemoMode(),
        _planAvecUneCoche,
      );
      expect(titre, findsOneWidget);

      await ModeDemoPlanAction.instance.respond(
        RequestOptions(method: 'PATCH', path: '/jeunes/demo/plan-action/taches/b', data: {'terminee': true}),
      );
      store.dispatch(_NouveauPlan(_planAvec(aFaite: true, bFaite: true)));
      await tester.pumpAndSettle();

      expect(titre, findsNothing);
      expect(await stockage.readAll(), isEmpty);
    });
  });

  group('présentation (B1 à B4)', () {
    testWidgets('« Continuer » fait défiler les 4 pages, sans « Passer », puis termine', (tester) async {
      final store = await _pump(tester, const PocBeneficesScreen());
      expect(find.text('Passer'), findsNothing);

      for (final titre in [
        PocOnboardingTextes.benefice2Surligne,
        PocOnboardingTextes.benefice3Surligne,
        PocOnboardingTextes.benefice4Surligne,
      ]) {
        await tester.tap(find.text(Strings.continueLabel));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(RegExp(RegExp.escape(titre.replaceAll('\n', ' ')))), findsOneWidget);
        expect(find.text('Passer'), findsNothing);
      }
      expect(find.text(PocOnboardingTextes.benefice4Description), findsOneWidget);
      expect(store.dispatchedActions.whereType<FirstLaunchOnboardingFinishAction>(), isEmpty);

      await tester.tap(find.text(Strings.continueLabel));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<FirstLaunchOnboardingFinishAction>(), hasLength(1));
    });
  });

  group('page de connexion classique (maquette « L - Login · Choisis un compte »)', () {
    testWidgets('montre le titre de la maquette et les deux organismes, sans « Tu commences comment ? »', (
      tester,
    ) async {
      await _pump(tester, const LoginPage());

      expect(find.text(PocOnboardingTextes.connexionTitre), findsOneWidget);
      expect(find.text(Strings.loginChooseAccountTitle), findsNothing);
      expect(find.text(Strings.loginChooseAccountDescription), findsOneWidget);
      expect(find.text(Strings.loginBottomSeetFranceTravailButton), findsOneWidget);
      expect(find.text(Strings.loginBottomSeetMissionLocaleButton), findsOneWidget);
      expect(find.text(Strings.loginNoAccountLabel), findsOneWidget);
      expect(find.text(Strings.legalInformation), findsOneWidget);
      expect(find.text(Strings.accessibilityPartiallyConform), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('« France Travail » connecte directement, sans fenêtre intermédiaire', (tester) async {
      final store = await _pump(tester, const LoginPage());

      await tester.tap(find.text(Strings.loginBottomSeetFranceTravailButton));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.POLE_EMPLOI);
    });

    testWidgets('« Mission Locale » connecte directement', (tester) async {
      final store = await _pump(tester, const LoginPage());

      await tester.tap(find.text(Strings.loginBottomSeetMissionLocaleButton));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.MILO);
    });

    testWidgets("« C'est parti, sans compte » crée le compte invité", (tester) async {
      final store = await _pump(tester, const LoginPage());

      await tester.ensureVisible(find.text(Strings.loginInviteActionCta));
      await tester.tap(find.text(Strings.loginInviteActionCta));
      await tester.pump(const Duration(seconds: 2));

      expect(store.dispatchedActions.whereType<RequestLoginAction>().single.mode, LoginMode.INVITE);
    });

    testWidgets('tient sur un petit écran avec le texte agrandi, sans débordement', (tester) async {
      tester.view.physicalSize = const Size(320, 568) * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: StoreSpy.withState(AppState.initialState()),
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(Strings.accessibilityPartiallyConform));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
