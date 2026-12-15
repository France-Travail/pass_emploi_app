import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/widgets/alerte_card.dart';

void main() {
  testWidgets('A11y 8.5 : au clavier, chaque carte d’alerte puis sa corbeille montrent le contour DSFR (E12)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(DsfrSpacings.s2w),
            child: Column(
              children: [
                for (final lieu in ['Nantes', 'Paris']) ...[
                  AlerteCardContent(
                    title: 'Emploi',
                    subtitle: lieu,
                    onDelete: () {},
                    onTap: () {},
                    trackingSource: AlerteCardTrackingSource.alertes,
                  ),
                  const SizedBox(height: DsfrSpacings.s3v),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final ring = find.byWidgetPredicate((widget) => widget is DsfrFocusWidget && widget.isFocused);
    expect(ring, findsNothing);

    for (final lieu in ['Nantes', 'Paris']) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      // La carte : un seul contour, autour de toute la carte.
      expect(ring, findsOneWidget);
      expect(find.descendant(of: ring, matching: find.text(lieu)), findsOneWidget);
      expect(_ringColor(tester, ring), DsfrColors.focus525);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      // Sa corbeille : le contour passe de la carte au bouton.
      expect(ring, findsOneWidget);
      expect(find.descendant(of: ring, matching: find.byTooltip('Supprimer l’alerte Emploi, $lieu')), findsOneWidget);
      expect(find.descendant(of: ring, matching: find.text(lieu)), findsNothing);
      expect(_ringColor(tester, ring), DsfrColors.focus525);
    }
  });
}

Color? _ringColor(WidgetTester tester, Finder ring) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(
      of: ring,
      matching: find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox) return false;
        final decoration = widget.decoration;
        return decoration is BoxDecoration && decoration.border?.top.strokeAlign == BorderSide.strokeAlignOutside;
      }),
    ),
  );
  return ((box.decoration as BoxDecoration).border as Border).top.color;
}
