import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_tertiary_navigation.dart';

void main() {
  // Avec la police des tests, chaque lettre est un carré de la taille du texte : les largeurs se calculent à la main.
  const labels = ['Conseiller', 'Actualité'];

  Future<void> pump(WidgetTester tester, {double largeur = 800, bool compact = false}) async {
    tester.view.physicalSize = Size(largeur, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultTabController(
          length: labels.length,
          child: Scaffold(
            body: DsfrTertiaryNavigation(labels: labels, compact: compact),
          ),
        ),
      ),
    );
  }

  testWidgets("par défaut, les libellés sont en 16 px, avec 16 px de chaque côté", (tester) async {
    await pump(tester);

    final onglets = tester.widget<TabBar>(find.byType(TabBar));
    expect(onglets.labelStyle?.fontSize, 16);
    expect(onglets.unselectedLabelStyle?.fontSize, 16);
    expect(onglets.labelPadding, const EdgeInsets.symmetric(horizontal: 16));
  });

  testWidgets("compact : les libellés passent en 14 px, avec 8 px de chaque côté", (tester) async {
    await pump(tester, compact: true);

    final onglets = tester.widget<TabBar>(find.byType(TabBar));
    expect(onglets.labelStyle?.fontSize, 14);
    expect(onglets.unselectedLabelStyle?.fontSize, 14);
    expect(onglets.labelPadding, const EdgeInsets.symmetric(horizontal: 8));
  });

  // Largeur utile : 360 - 16 = 344 px. Taille normale : 19 lettres x 16 + 2 x 32 = 368 px.
  // Compact : 19 lettres x 14 + 2 x 16 = 298 px.
  testWidgets("des onglets trop larges pour l'écran tiennent sur une ligne en compact", (tester) async {
    await pump(tester, largeur: 360);
    expect(find.byType(TabBar), findsNothing);

    await pump(tester, largeur: 360, compact: true);
    expect(find.byType(TabBar), findsOneWidget);
    expect(tester.getTopRight(find.text('Actualité')).dx, lessThan(360));
  });
}
