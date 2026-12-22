import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_card_stack.dart';

void main() {
  const currentKey = ValueKey("courante");

  Widget stack({void Function(DecisionProposition, {required bool byGesture})? onSwiped}) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            height: 400,
            child: OrientationCardStack(
              current: const ColoredBox(key: currentKey, color: Colors.white),
              next: const SizedBox(),
              onSwiped: onSwiped ?? (_, {required byGesture}) {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets("reprendre la carte pendant son retour au centre ne la fait pas sauter", (tester) async {
    await tester.pumpWidget(stack());
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(currentKey)));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    final enRetour = tester.getCenter(find.byKey(currentKey)).dx;

    final reprise = await tester.startGesture(tester.getCenter(find.byKey(currentKey)));
    await reprise.moveBy(const Offset(30, 0));
    await reprise.moveBy(const Offset(30, 0));
    await tester.pump();
    final reprisee = tester.getCenter(find.byKey(currentKey)).dx;

    expect(reprisee - enRetour, inInclusiveRange(0, 60));
    await reprise.up();
    await tester.pumpAndSettle();
  });

  testWidgets("un départ par geste est signalé comme un geste", (tester) async {
    final calls = <(DecisionProposition, bool)>[];
    await tester.pumpWidget(stack(onSwiped: (decision, {required byGesture}) => calls.add((decision, byGesture))));

    await tester.drag(find.byKey(currentKey), const Offset(250, 0));
    await tester.pumpAndSettle();

    expect(calls, [(DecisionProposition.aime, true)]);
  });

  testWidgets("un départ demandé par un bouton n'est pas signalé comme un geste", (tester) async {
    final calls = <(DecisionProposition, bool)>[];
    await tester.pumpWidget(stack(onSwiped: (decision, {required byGesture}) => calls.add((decision, byGesture))));

    final departure = tester
        .state<OrientationCardStackState>(find.byType(OrientationCardStack))
        .swipe(
          DecisionProposition.passe,
        );
    await tester.pumpAndSettle();
    await departure;

    expect(calls, [(DecisionProposition.passe, false)]);
  });
}
