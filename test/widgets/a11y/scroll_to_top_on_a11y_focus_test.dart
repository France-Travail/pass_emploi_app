import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_bottom_sheet.dart';

// A11y 10.2 (audit RAAM du 15/10/2026) : TalkBack reboucle sur le premier élément de l'écran après le dernier. Quand cet
// élément (titre, « Retour », « Fermer ») reçoit le focus du lecteur d'écran, le contenu qui défile repart du haut.
void main() {
  Widget items() => Column(children: [for (var i = 0; i < 40; i++) SizedBox(height: 80, child: Text('Item $i'))]);

  void focus(WidgetTester tester, Finder finder) {
    final node = tester.getSemantics(finder);
    node.owner!.performAction(node.id, SemanticsAction.didGainAccessibilityFocus);
  }

  ScrollPosition mainPosition(WidgetTester tester) {
    return tester.state<ScrollableState>(find.byType(Scrollable).first).position;
  }

  testWidgets('PrimaryAppBar : le focus sur le titre ramène le contenu en haut', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: const PrimaryAppBar(title: 'Offres'),
          body: SingleChildScrollView(child: items()),
        ),
      ),
    );
    final position = mainPosition(tester);
    position.jumpTo(1500);
    await tester.pump();

    focus(tester, find.text('Offres'));
    await tester.pump();

    expect(position.pixels, 0);
    semantics.dispose();
  });

  testWidgets('SecondaryAppBar : le focus sur le titre ramène le contenu en haut', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: const SecondaryAppBar(title: 'Filtres'),
          body: ListView(children: [items()]),
        ),
      ),
    );
    final position = mainPosition(tester);
    position.jumpTo(1500);
    await tester.pump();

    focus(tester, find.text('Filtres'));
    await tester.pump();

    expect(position.pixels, 0);
    semantics.dispose();
  });

  testWidgets('BackAppBar : le focus sur « Retour » ramène le contenu en haut, le bouton reste un seul nœud', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: const BackAppBar(),
          body: SingleChildScrollView(child: items()),
        ),
      ),
    );
    final position = mainPosition(tester);
    position.jumpTo(1500);
    await tester.pump();

    expect(
      tester.getSemantics(find.text(Strings.back)),
      isSemantics(
        label: Strings.back,
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    focus(tester, find.text(Strings.back));
    await tester.pump();

    expect(position.pixels, 0);
    semantics.dispose();
  });

  testWidgets('DsfrBottomSheet : le focus sur « Fermer » ramène le contenu de la fenêtre en haut', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DsfrBottomSheet(child: items())),
      ),
    );
    final position = mainPosition(tester);
    position.jumpTo(1500);
    await tester.pump();

    focus(tester, find.text(Strings.close));
    await tester.pump();

    expect(position.pixels, 0);
    semantics.dispose();
  });

  testWidgets('sans focus du lecteur d’écran, la position est conservée', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: const BackAppBar(),
          body: SingleChildScrollView(child: items()),
        ),
      ),
    );
    final position = mainPosition(tester);
    position.jumpTo(1500);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(position.pixels, 1500);
  });

  testWidgets('ne touche ni aux listes horizontales, ni aux sélecteurs à roue, ni aux champs de saisie', (tester) async {
    final semantics = tester.ensureSemantics();
    final horizontal = ScrollController();
    final wheel = FixedExtentScrollController();
    final field = ScrollController();
    addTearDown(horizontal.dispose);
    addTearDown(wheel.dispose);
    addTearDown(field.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: const PrimaryAppBar(title: 'Titre'),
          body: Column(
            children: [
              SizedBox(
                height: 50,
                child: ListView(
                  controller: horizontal,
                  scrollDirection: Axis.horizontal,
                  children: [for (var i = 0; i < 40; i++) SizedBox(width: 80, child: Text('H$i'))],
                ),
              ),
              SizedBox(
                height: 150,
                child: ListWheelScrollView(
                  controller: wheel,
                  itemExtent: 40,
                  children: [for (var i = 0; i < 40; i++) Text('R$i')],
                ),
              ),
              TextField(
                scrollController: field,
                maxLines: 2,
                controller: TextEditingController(text: List.filled(20, 'ligne').join('\n')),
              ),
            ],
          ),
        ),
      ),
    );
    horizontal.jumpTo(400);
    wheel.jumpToItem(10);
    field.jumpTo(100);
    await tester.pump();

    focus(tester, find.text('Titre'));
    await tester.pump();

    expect(horizontal.offset, 400);
    expect(wheel.selectedItem, 10);
    expect(field.offset, 100);
    semantics.dispose();
  });
}
