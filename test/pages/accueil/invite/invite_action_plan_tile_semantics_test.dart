import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/ui/strings.dart';

void main() {
  const caseKey = Key('case');

  Future<SemanticsHandle> pumpTile(WidgetTester tester, ActionPlanAction action) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InviteActionPlanActionTile(
            focusKey: const GlobalObjectKey(caseKey),
            action: action,
            onToggleDone: () {},
            onDelete: () {},
          ),
        ),
      ),
    );
    return semantics;
  }

  String hintDeLaCase(WidgetTester tester) =>
      tester.getSemantics(find.byKey(const GlobalObjectKey(caseKey))).hint;

  String nomDeLaCase(WidgetTester tester) =>
      tester.getSemantics(find.byKey(const GlobalObjectKey(caseKey))).label;

  testWidgets('la case non cochée à déclarer annonce qu’elle ouvre le formulaire', (tester) async {
    final semantics = await pumpTile(
      tester,
      const ActionPlanAction(
        id: 'a',
        label: 'Je crée mon CV',
        kind: ActionPlanActionKind.advice,
        declarationRequise: true,
      ),
    );

    expect(nomDeLaCase(tester), 'Je crée mon CV, ${Strings.actionPlanDeclarationOuvreFormulaireA11y}');
    semantics.dispose();
  });

  // A11y 5.1, E01 (contre-audit du 15/12/2026) : avec une aide séparée, TalkBack lisait la case sans son rôle.
  testWidgets('Android : la case est une case à cocher au nom seul, l’aide à la fin du nom', (tester) async {
    final semantics = await pumpTile(
      tester,
      const ActionPlanAction(
        id: 'a',
        label: 'Je crée mon CV',
        kind: ActionPlanActionKind.advice,
        declarationRequise: true,
      ),
    );

    final caseACocher = tester.getSemantics(find.byKey(const GlobalObjectKey(caseKey)));
    // Case à cocher hors groupe exclusif : rôle « Check box » (android.widget.CheckBox) côté moteur.
    expect(
      caseACocher,
      isSemantics(
        label: 'Je crée mon CV, ${Strings.actionPlanDeclarationOuvreFormulaireA11y}',
        hint: '',
        hasCheckedState: true,
        isChecked: false,
        isInMutuallyExclusiveGroup: false,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('iOS : l’aide reste une aide', variant: TargetPlatformVariant.only(TargetPlatform.iOS), (tester) async {
    final semantics = await pumpTile(
      tester,
      const ActionPlanAction(
        id: 'a',
        label: 'Je crée mon CV',
        kind: ActionPlanActionKind.advice,
        declarationRequise: true,
      ),
    );

    expect(nomDeLaCase(tester), 'Je crée mon CV');
    expect(hintDeLaCase(tester), Strings.actionPlanDeclarationOuvreFormulaireA11y);
    semantics.dispose();
  });

  testWidgets('la case cochée à déclarer garde son aide habituelle, à la fin du nom sur Android', (tester) async {
    final semantics = await pumpTile(
      tester,
      const ActionPlanAction(
        id: 'a',
        label: 'Je crée mon CV',
        kind: ActionPlanActionKind.advice,
        declarationRequise: true,
        done: true,
        serviceName: 'Service',
      ),
    );

    expect(nomDeLaCase(tester), 'Je crée mon CV, Service');
    semantics.dispose();
  });

  testWidgets('la case sans déclaration garde son aide habituelle, à la fin du nom sur Android', (tester) async {
    final semantics = await pumpTile(
      tester,
      const ActionPlanAction(id: 'a', label: 'Je crée mon CV', kind: ActionPlanActionKind.advice, serviceName: 'Service'),
    );

    expect(nomDeLaCase(tester), 'Je crée mon CV, Service');
    semantics.dispose();
  });
}
