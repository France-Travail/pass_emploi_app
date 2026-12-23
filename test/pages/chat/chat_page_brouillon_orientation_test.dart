import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_middleware.dart';
import 'package:pass_emploi_app/models/chat/message.dart';
import 'package:pass_emploi_app/models/chat/sender.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/main_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_aucun_favori_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_favoris_page.dart';
import 'package:pass_emploi_app/presentation/router_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/platform.dart';
import 'package:redux/redux.dart';

import '../../doubles/mocks.dart';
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

  Future<void> openMessagerieThenPush(WidgetTester tester, Route<void> route, {String? brouillon}) async {
    final repository = MockOrientationFavorisRepository();
    when(() => repository.get(any())).thenAnswer((_) async => <PropositionMetier>[]);
    var state = givenState().loggedInMiloUser().chatSuccess([message('premier')]);
    if (brouillon != null) state = state.chatBrouillon(brouillon);
    store = Store<AppState>(reducer, initialState: state, middleware: [OrientationFavorisMiddleware(repository).call]);
    store.dispatch(HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation));
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('fr', 'FR')],
          home: const _Routeur(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    Navigator.of(tester.element(find.byType(MainPage))).push(route);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  String champ(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!.text;

  Future<void> parlerAuConseiller(WidgetTester tester) async {
    await tester.ensureVisible(find.text(Strings.orientationAucunFavoriEnParler));
    await tester.tap(find.text(Strings.orientationAucunFavoriEnParler));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final (page, route) in [
    ("des favoris vides", OrientationFavorisPage.route()),
    ("des favoris absents", OrientationAucunFavoriPage.route()),
  ]) {
    testWidgets("depuis la page $page, la messagerie déjà ouverte affiche le message prérempli", (tester) async {
      await openMessagerieThenPush(tester, route);

      await parlerAuConseiller(tester);

      expect(find.byType(OrientationFavorisPage), findsNothing);
      expect(find.byType(OrientationAucunFavoriPage), findsNothing);
      expect(champ(tester), Strings.orientationMessageConseillerAucunFavori);
      expect(store.state.chatBrouillonState.brouillon, Strings.orientationMessageConseillerAucunFavori);
    });
  }

  testWidgets("un brouillon déjà écrit dans la messagerie ouverte n'est pas remplacé", (tester) async {
    await openMessagerieThenPush(tester, OrientationAucunFavoriPage.route(), brouillon: 'Un message en cours');

    await parlerAuConseiller(tester);

    expect(champ(tester), 'Un message en cours');
    expect(store.state.chatBrouillonState.brouillon, 'Un message en cours');
  });
}

class _Routeur extends StatelessWidget {
  const _Routeur();

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, RouterPageViewModel>(
      converter: (store) => RouterPageViewModel.create(store, PlatformUtils.getPlatform),
      onWillChange: (_, _) => Navigator.of(context).popUntil((route) => route.isFirst),
      builder: (context, viewModel) =>
          MainPage(displayState: viewModel.mainPageDisplayState, deepLinkKey: viewModel.deepLinkKey),
      distinct: true,
    );
  }
}
