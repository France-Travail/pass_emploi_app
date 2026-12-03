import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_tertiary_navigation.dart';

void main() {
  // Avec la police des tests, chaque lettre est un carré de la taille du texte : les largeurs se calculent à la main.
  const labels = ['Conseiller', 'Assistant'];

  Future<void> pump(
    WidgetTester tester, {
    double largeur = 800,
    Map<int, String> etiquettes = const {},
    Map<int, int> pastilles = const {},
    bool compact = false,
  }) async {
    tester.view.physicalSize = Size(largeur, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultTabController(
          length: labels.length,
          child: Scaffold(
            body: DsfrTertiaryNavigation(
              labels: labels,
              tagByTabIndex: etiquettes,
              badgeCountByTabIndex: pastilles,
              compact: compact,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets("sans étiquette, un onglet n'affiche que son libellé", (tester) async {
    await pump(tester);

    expect(find.text('Conseiller'), findsOneWidget);
    expect(find.text('Assistant'), findsOneWidget);
    expect(find.text('IA'), findsNothing);
  });

  testWidgets("l'étiquette s'affiche dans son onglet, après le libellé et avant la pastille", (tester) async {
    await pump(tester, etiquettes: {1: 'IA'}, pastilles: {1: 2});

    final onglet = find.ancestor(of: find.text('Assistant'), matching: find.byType(Tab));
    expect(find.descendant(of: onglet, matching: find.text('IA')), findsOneWidget);
    expect(tester.getTopLeft(find.text('IA')).dx, greaterThan(tester.getTopRight(find.text('Assistant')).dx));
    expect(tester.getTopLeft(find.text('2')).dx, greaterThan(tester.getTopRight(find.text('IA')).dx));
  });

  testWidgets("A11y : l'étiquette est lue avec le libellé de son onglet", (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, etiquettes: {1: 'IA'});

    final onglet = tester.getSemantics(find.text('Assistant'));

    expect(onglet.label.replaceAll('\n', ' '), startsWith('Assistant IA'));
    expect(onglet, isSemantics(hasSelectedState: true, isSelected: false, hasTapAction: true));
    semantics.dispose();
  });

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

  // Largeur utile : 400 - 16 = 384 px. Taille normale : 19 lettres x 16 + 2 x 32 + étiquette 44 = 412 px.
  // Compact : 19 lettres x 14 + 2 x 16 + étiquette 44 = 342 px.
  testWidgets("des onglets trop larges pour l'écran tiennent sur une ligne en compact", (tester) async {
    await pump(tester, largeur: 400, etiquettes: {1: 'IA'});
    expect(find.byType(TabBar), findsNothing);

    await pump(tester, largeur: 400, etiquettes: {1: 'IA'}, compact: true);
    expect(find.byType(TabBar), findsOneWidget);
    expect(tester.getTopRight(find.text('IA')).dx, lessThan(400));
  });

  testWidgets("l'étiquette compte dans la largeur : sans elle, les mêmes onglets tiennent sur une ligne", (
    tester,
  ) async {
    await pump(tester, largeur: 400);

    expect(find.byType(TabBar), findsOneWidget);
  });

  testWidgets("A11y 8.2 : sur plusieurs lignes, l'étiquette reste affichée et lue avec le libellé", (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, largeur: 300, etiquettes: {1: 'IA'});

    expect(find.byType(TabBar), findsNothing);
    expect(find.text('IA'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Assistant IA, ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Conseiller, ')), findsOneWidget);
    semantics.dispose();
  });
}
