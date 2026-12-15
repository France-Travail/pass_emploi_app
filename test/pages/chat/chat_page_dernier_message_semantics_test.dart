import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/chat/message.dart';
import 'package:pass_emploi_app/models/chat/sender.dart';
import 'package:pass_emploi_app/models/rendezvous.dart';
import 'package:pass_emploi_app/pages/chat/chat_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../doubles/spies.dart';
import '../../dsl/app_state_dsl.dart';

// A11y 10.2 (contre-audit Access42, E11-10.2) : le dernier message est un seul élément pour le lecteur d'écran,
// « Dernier message : » suivi de son contenu, quel que soit son type.
void main() {
  Message message(String id, MessageType type, Sender sender, {MessageOffre? offre, Event? event}) {
    return Message(
      id: id,
      content: 'Contenu $id',
      creationDate: DateTime.now(),
      sentBy: sender,
      type: type,
      sendingStatus: MessageSendingStatus.sent,
      contentStatus: MessageContentStatus.content,
      pieceJointes: [],
      offre: offre,
      event: event,
    );
  }

  Future<List<SemanticsData>> nodesAfterOpeningChatEndingWith(WidgetTester tester, Message lastMessage) async {
    final messages = [message('premier', MessageType.message, Sender.conseiller), lastMessage];
    final store = StoreSpy.withState(givenState().loggedInPoleEmploiUser().chatSuccess(messages));
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('fr', 'FR')],
          home: ChatPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final nodes = <SemanticsData>[];
    void collect(SemanticsNode node) {
      nodes.add(node.getSemanticsData());
      node.visitChildren((child) {
        collect(child);
        return true;
      });
    }

    collect(tester.renderObject(find.byType(ChatPage)).owner!.semanticsOwner!.rootSemanticsNode!);
    return nodes;
  }

  SemanticsData lastMessageNode(List<SemanticsData> nodes) {
    final candidates = nodes.where((node) => node.label.startsWith(Strings.chatA11yLastMessage.trim()));
    expect(candidates, hasLength(1));
    return candidates.single;
  }

  final partages = {
    'une offre partagée': message(
      'offre',
      MessageType.offre,
      Sender.jeune,
      offre: MessageOffre('343', 'Employé de rayon', OffreType.emploi),
    ),
    'un événement partagé': message(
      'event',
      MessageType.event,
      Sender.conseiller,
      event: Event(id: 'e', type: RendezvousTypeCode.ATELIER, titre: 'Atelier CV'),
    ),
  };

  for (final partage in partages.entries) {
    testWidgets('quand le dernier message est ${partage.key}, « Dernier message : » est lu avec la carte, '
        'qui garde son rôle de bouton et ses actions', (tester) async {
      final handle = tester.ensureSemantics();
      final lastMessage = partage.value;
      final titre = lastMessage.offre?.titre ?? lastMessage.event!.titre;

      final node = lastMessageNode(await nodesAfterOpeningChatEndingWith(tester, lastMessage));

      expect(node.label, contains('Contenu ${lastMessage.id}'));
      expect(node.label, contains(titre));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.hasAction(SemanticsAction.tap), isTrue);
      expect(node.hasAction(SemanticsAction.longPress), isTrue);
      expect(node.hasAction(SemanticsAction.customAction), isTrue);
      handle.dispose();
    });
  }

  testWidgets('quand le dernier message est un texte, il reste un seul élément « Dernier message : »', (tester) async {
    final handle = tester.ensureSemantics();

    final nodes = await nodesAfterOpeningChatEndingWith(tester, message('texte', MessageType.message, Sender.jeune));
    final node = lastMessageNode(nodes);

    expect(node.label, contains(Strings.chatA11yMessageFromMe.trim()));
    expect(node.label, contains('Contenu texte'));
    expect(node.hasAction(SemanticsAction.longPress), isTrue);
    handle.dispose();
  });
}
