import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/chat/chat_list_view.dart';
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

  group('liste inversée (Messages, E11-10.2)', () {
    // Comme ChatHomePage et ChatPage : le titre se donne le focus à l'ouverture, la liste inversée s'ouvre sur les
    // derniers messages (en bas) et le dernier message se donne aussi le focus.
    Widget chat() {
      return MaterialApp(
        home: Scaffold(
          appBar: const PrimaryAppBar(title: 'Messages', withAutofocusA11y: true),
          body: SingleChildScrollView(
            reverse: true,
            child: Column(
              children: [
                ChatListView(
                  reversedItems: List.filled(40, null),
                  itemBuilder: (context, index) {
                    final message = SizedBox(height: 80, child: Text('Message $index'));
                    return index == 0 ? AutoFocusA11y(child: message) : message;
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    double top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

    testWidgets('le focus sur le titre place la liste sur le plus ancien message', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(chat());
      await tester.pump(const Duration(seconds: 4));
      final position = mainPosition(tester);
      expect(position.pixels, 0);
      expect(top(tester, 'Message 39'), lessThan(0));

      focus(tester, find.text('Messages'));
      await tester.pump();

      expect(position.maxScrollExtent, greaterThan(0));
      expect(position.pixels, position.maxScrollExtent);
      expect(top(tester, 'Message 39'), inInclusiveRange(PrimaryAppBar.toolBarHeight, 200));
      semantics.dispose();
    });

    testWidgets('à l’ouverture, le focus donné au titre ne déplace pas la liste, qui reste sur les derniers messages', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(chat());
      await tester.pump(const Duration(milliseconds: 200));
      final position = mainPosition(tester);

      // TalkBack suit la demande de focus du titre (AutoFocusA11y), puis celle du dernier message.
      focus(tester, find.text('Messages'));
      await tester.pump();

      expect(position.pixels, 0);
      expect(top(tester, 'Message 0'), lessThan(600));
      semantics.dispose();
    });
  });

  // Onglet « Ma mission locale » de l'écran Messages : liste inversée construite à la demande.
  testWidgets('liste inversée construite à la demande : le focus sur le titre atteint le plus ancien élément', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: const PrimaryAppBar(title: 'Messages'),
          body: ListView.builder(
            reverse: true,
            itemCount: 300,
            itemBuilder: (_, i) => SizedBox(height: 40.0 + (i % 7) * 37, child: Text('Actualité $i')),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 4));

    focus(tester, find.text('Messages'));
    await tester.pumpAndSettle();

    final position = mainPosition(tester);
    expect(position.pixels, position.maxScrollExtent);
    expect(tester.getTopLeft(find.text('Actualité 299')).dy, PrimaryAppBar.toolBarHeight);
    semantics.dispose();
  });
}
