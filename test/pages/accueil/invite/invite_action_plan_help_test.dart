import 'dart:ui' show SemanticsRole;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_accueil_body.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_help.dart';
import 'package:pass_emploi_app/presentation/accueil/invite_accueil_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../../doubles/spies.dart';
import '../../../dsl/app_state_dsl.dart';

void main() {
  const plan = ActionPlan(
    id: 'plan',
    greeting: '',
    objectives: [
      ActionPlanObjective(
        id: 'objectif',
        title: 'Passer mon permis',
        theme: 'PERMIS',
        actions: [
          ActionPlanAction(id: 'a', label: 'Je cherche une auto-école', kind: ActionPlanActionKind.advice),
        ],
      ),
    ],
  );

  for (final help in InvitePlanHelp.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('aide $help, titre et liste sans émojis dans la lecture, texte ×$scale', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: SizedBox(width: 288, child: InviteActionPlanHelp(help: help)),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSemantics(find.text(Strings.inviteAccueilPlanHelpTitle)).headingLevel, 3);
        final labels = [
          Strings.inviteAccueilPlanHelpCheck,
          if (help == InvitePlanHelp.autonome)
            Strings.inviteAccueilPlanHelpProgress
          else ...[
            Strings.inviteAccueilPlanHelpAgenda,
            Strings.inviteAccueilPlanHelpConseiller,
          ],
          Strings.inviteAccueilPlanHelpDelete,
        ];
        for (final label in labels) {
          final item = tester.getSemantics(find.text(label));
          expect(item.label, label);
          expect(item.getSemanticsData().role, SemanticsRole.listItem);
        }
        expect(find.bySemanticsLabel(RegExp('✅|📈|📅|👩|🗑')), findsNothing);
        expect(
          find.text(Strings.inviteAccueilPlanHelpProgress),
          help == InvitePlanHelp.autonome ? findsOne : findsNothing,
        );
        expect(
          find.text(Strings.inviteAccueilPlanHelpAgenda),
          help == InvitePlanHelp.accompagne ? findsOne : findsNothing,
        );
      });
    }
  }

  testWidgets('la première coche retire l’aide de l’accueil et de la lecture sans replier l’objectif', (tester) async {
    final storage = FlutterSecureStorageSpy(delay: Duration.zero);
    final repository = ActionPlanRepository(Dio(), storage);
    await repository.savePlan(plan);
    final store = givenState().loggedInUser(loginMode: LoginMode.INVITE).store((factory) {
      factory.actionPlanRepository = repository;
      factory.actionPlanHelpRepository = ActionPlanHelpRepository(storage, repository);
    });
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(home: Scaffold(body: InviteAccueilBody())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(Strings.inviteAccueilPlanHelpTitle), findsOne);
    expect(find.text(Strings.inviteAccueilPlanHelpProgress), findsOne);
    await tester.tap(find.text('Passer mon permis'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.inviteAccueilPlanHelpTitle), findsOne);
    for (final checked in [true, false]) {
      final checkbox = find.byType(DsfrCheckboxIcon);
      await tester.ensureVisible(checkbox);
      await tester.pumpAndSettle();
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(tester.widget<DsfrCheckboxIcon>(checkbox).value, checked);
      expect(find.text(Strings.inviteAccueilPlanHelpTitle), findsNothing);
      expect(find.bySemanticsLabel(Strings.inviteAccueilPlanHelpTitle), findsNothing);
      expect(find.text('Je cherche une auto-école'), findsOne);
    }
  });

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets('la première case reste en place avec le même nœud de lecture à 200 % sur $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final storage = FlutterSecureStorageSpy(delay: Duration.zero);
      final repository = ActionPlanRepository(Dio(), storage);
      await repository.savePlan(
        plan.copyWith(
          objectives: [
            for (var i = 0; i < 5; i++)
              ActionPlanObjective(
                id: 'objectif$i',
                title: 'Passer mon permis $i',
                theme: 'PERMIS',
                actions: [
                  for (var j = 0; j < 5; j++)
                    ActionPlanAction(
                      id: 'a$i$j',
                      label: 'Je cherche une auto-école',
                      kind: ActionPlanActionKind.advice,
                    ),
                ],
              ),
          ],
        ),
      );
      final store = givenState().loggedInUser(loginMode: LoginMode.INVITE).store((factory) {
        factory.actionPlanRepository = repository;
        factory.actionPlanHelpRepository = ActionPlanHelpRepository(storage, repository);
      });
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: MaterialApp(home: Scaffold(body: InviteAccueilBody())),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('Passer mon permis 0');
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      await tester.tap(title);
      await tester.pumpAndSettle();
      final checkbox = find.byType(DsfrCheckboxIcon).first;
      await tester.ensureVisible(checkbox);
      await tester.pumpAndSettle();
      final before = tester.getRect(checkbox);
      final nodeId = tester.getSemantics(checkbox).id;
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(find.text(Strings.inviteAccueilPlanHelpTitle), findsNothing);
      expect(checkbox.hitTestable(), findsOneWidget);
      expect(tester.getRect(checkbox).top, closeTo(before.top, 1));
      expect(tester.getSemantics(checkbox).id, nodeId);
    });
  }

  test('la variante autonome est réservée aux invités et aux espaces candidats', () async {
    for (final (state, variant) in [
      (givenState().loggedInUser(loginMode: LoginMode.INVITE), InvitePlanHelp.autonome),
      (
        givenState().loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat),
        InvitePlanHelp.autonome,
      ),
      (givenState().loggedInMiloUser(), InvitePlanHelp.accompagne),
      (givenState().loggedInPoleEmploiUser(), InvitePlanHelp.accompagne),
      (givenPassEmploiState(), null),
    ]) {
      final store = state.copyWith(actionPlanState: ActionPlanSuccessState(plan, showHelp: true)).store();
      final vm = InviteAccueilViewModel.create(store);
      expect(vm.planHelp, variant);
      if (variant == null) {
        expect(vm.planTitle, Strings.inviteAccueilPlanTitle);
      } else {
        expect(vm.planTitle, Strings.inviteAccueilSuggestionsTitle);
        expect(vm.planSubtitle, Strings.inviteAccueilSuggestionsSubtitle);
      }
    }
  });
}
