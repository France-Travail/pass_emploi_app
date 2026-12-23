import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/chat/brouillon/chat_brouillon_actions.dart';
import 'package:pass_emploi_app/features/chat/messages/chat_actions.dart';
import 'package:pass_emploi_app/models/chat/message.dart';
import 'package:pass_emploi_app/models/chat/sender.dart';
import 'package:pass_emploi_app/pages/chat/chat_page.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

import '../../dsl/app_state_dsl.dart';

void main() {
  late Store<AppState> store;

  Message message(String id) {
    return Message(
      id: id,
      content: 'Contenu $id',
      creationDate: DateTime.now(),
      sentBy: Sender.conseiller,
      type: MessageType.message,
      sendingStatus: MessageSendingStatus.sent,
      contentStatus: MessageContentStatus.content,
      pieceJointes: [],
    );
  }

  Future<void> openChat(WidgetTester tester, {String? brouillon}) async {
    var state = givenState().loggedInPoleEmploiUser().chatSuccess([message('premier')]);
    if (brouillon != null) state = state.chatBrouillon(brouillon);
    store = Store<AppState>(reducer, initialState: state);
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
  }

  String champ(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('le brouillon enregistré avant l\'ouverture est dans le champ', (tester) async {
    await openChat(tester, brouillon: 'Bonjour');

    expect(champ(tester), 'Bonjour');
  });

  testWidgets('un brouillon posé alors que la messagerie est affichée n\'est pas effacé quand elle se ferme', (
    tester,
  ) async {
    await openChat(tester);
    store.dispatch(SaveChatBrouillonAction('Bonjour, je voudrais en parler'));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());

    expect(store.state.chatBrouillonState.brouillon, 'Bonjour, je voudrais en parler');
  });

  testWidgets('le texte tapé est enregistré quand la messagerie se ferme', (tester) async {
    await openChat(tester);
    await tester.enterText(find.byType(TextField), 'Ce que je tape');

    await tester.pumpWidget(const SizedBox());

    expect(store.state.chatBrouillonState.brouillon, 'Ce que je tape');
  });

  testWidgets('le texte tapé remplace le brouillon chargé quand la messagerie se ferme', (tester) async {
    await openChat(tester, brouillon: 'Ancien brouillon');
    await tester.enterText(find.byType(TextField), 'Ce que je tape');

    await tester.pumpWidget(const SizedBox());

    expect(store.state.chatBrouillonState.brouillon, 'Ce que je tape');
  });

  testWidgets('un champ vidé par le jeune efface le brouillon quand la messagerie se ferme', (tester) async {
    await openChat(tester, brouillon: 'Ancien brouillon');
    await tester.enterText(find.byType(TextField), '');

    await tester.pumpWidget(const SizedBox());

    expect(store.state.chatBrouillonState.brouillon, '');
  });

  testWidgets('un nouveau message reçu ne remplace pas ce que le jeune est en train d\'écrire', (tester) async {
    await openChat(tester, brouillon: 'Ancien brouillon');
    await tester.enterText(find.byType(TextField), 'Ce que je tape');

    store.dispatch(ChatSuccessAction([message('premier'), message('second')]));
    await tester.pump();

    expect(champ(tester), 'Ce que je tape');
  });
}
