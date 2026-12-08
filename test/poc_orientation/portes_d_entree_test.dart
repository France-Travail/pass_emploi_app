import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/chargement_et_pret.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

import '../doubles/spies.dart';

ActionPlanAction _action(String id) {
  return ActionPlanAction(id: id, label: 'Action $id', kind: ActionPlanActionKind.advice, done: false);
}

ActionPlanObjective _objectif(String id, String theme, List<ActionPlanAction> actions) {
  return ActionPlanObjective(id: id, title: 'Objectif $id', theme: theme, actions: actions);
}

final _plan = ActionPlan(
  id: 'plan',
  greeting: '',
  objectives: [
    _objectif('1', 'DECOUVRIR_METIERS', [_action('a')]),
    _objectif('2', 'PAS_DE_PERMIS', [_action('b')]),
    _objectif('3', 'FIN_DE_MOIS', [_action('c')]),
  ],
);

Future<void> _suggestionsPretes(WidgetTester tester, {ValueChanged<String?>? onCommencer}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    StoreProvider<AppState>(
      store: StoreSpy.withState(AppState.initialState()),
      child: MaterialApp(
        home: Scaffold(
          body: PocSuggestionsPretes(plan: _plan, prenom: 'Léa', onCommencer: onCommencer ?? (_) {}),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Fin du questionnaire', () {
    // Choix de Steph (03/12) : le test s'ouvre seulement quand le jeune touche une de ses portes (tuile du plan,
    // assistant IA, offres), jamais tout seul après le questionnaire, même si le jeune ne sait pas encore quel métier.
    testWidgets('« C’est prêt » ne propose pas le test : le bouton mène au 1er objectif du plan', (tester) async {
      String? choisi;
      await _suggestionsPretes(tester, onCommencer: (objectifId) => choisi = objectifId);

      expect(find.textContaining('métiers faits pour'), findsNothing);
      expect(find.text(QuestionnaireObjectif.decouvrirMetiers.label), findsOneWidget);
      expect(find.text(QuestionnaireFrein.pasDePermis.label), findsOneWidget);
      expect(find.text(QuestionnaireFrein.finDeMois.label), findsOneWidget);

      await tester.tap(find.text(PocOnboardingTextes.pretCommencer));
      await tester.pump(const Duration(seconds: 2));

      expect(choisi, '1');
    });
  });

  group('Assistant', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final assistant = PocAssistant.instance;

    setUp(() async {
      ModeDemoPlanAction.instance.start(missionLocale: false);
      assistant
        ..delaiReponse = Duration.zero
        ..delaiSuite = Duration.zero
        ..demarrerDemo();
      await assistant.preparer();
    });

    for (final (demande, plan) in [(PocAssistantTextes.demandeMetier, true), (PocAssistantTextes.vagueMetier, false)]) {
      test('« $demande » : la tuile du test, puis « Plus tard » ou « J’ai déjà un métier en tête »', () async {
        final contexte = PocAssistantContexte(
          plan: plan ? ActionPlan.fromApiJson(await ModeDemoPlanAction.instance.planJson()) : null,
          prenom: 'Paul',
        );
        assistant.ouvrir(contexte);

        await assistant.demander(demande, contexte);

        final reponse = assistant.fil.whereType<PocAssistantMessageIa>().last;
        expect(reponse.texte, ParcoursMetiersTextes.assistantReponse);
        expect(reponse.pieces.single, isA<PocAssistantPieceTestMetiers>());
        expect(
          [for (final choix in assistant.choix) choix.libelle],
          [
            PocAssistantTextes.plusTard,
            ParcoursMetiersTextes.introMetierEnTete,
          ],
        );

        await assistant.choisir(assistant.choix.last, contexte);

        expect(assistant.fil.whereType<PocAssistantMessageJeune>().last.texte, ParcoursMetiersTextes.introMetierEnTete);
        expect(assistant.choix, isEmpty);
      });
    }
  });
}
