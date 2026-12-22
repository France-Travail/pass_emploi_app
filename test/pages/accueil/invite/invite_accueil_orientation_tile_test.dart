import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_accueil_body.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_entry_tile.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_repository.dart';
import 'package:redux/redux.dart';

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

  Future<void> pumpBody(WidgetTester tester, AppState state) async {
    final storage = FlutterSecureStorageSpy(delay: Duration.zero);
    final repository = ActionPlanRepository(Dio(), storage);
    await repository.savePlan(plan);
    final Store<AppState> store = state.loggedInUser(loginMode: LoginMode.INVITE).store((factory) {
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
  }

  testWidgets('1j1s : la tuile orientation précède le plan d’action', (tester) async {
    await pumpBody(tester, givenState());

    final tile = find.byType(OrientationEntryTile);
    expect(tile, findsOneWidget);
    expect(tester.getRect(tile).bottom, lessThan(tester.getRect(find.byType(InviteActionPlanSection)).top));
  });

  testWidgets('pass emploi : pas de tuile orientation', (tester) async {
    await pumpBody(tester, givenPassEmploiState());

    expect(find.byType(InviteActionPlanSection), findsOneWidget);
    expect(find.byType(OrientationEntryTile), findsNothing);
  });
}
