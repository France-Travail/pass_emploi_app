import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart' hide Retry;
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_middleware.dart';
import 'package:pass_emploi_app/features/auto_inscription/auto_inscription_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_state.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/pages/auto_inscription_page.dart';
import 'package:pass_emploi_app/pages/rendezvous/rendezvous_details_page.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_state_source.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/auto_inscription_repository.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/retry.dart';
import 'package:redux/redux.dart';

import '../doubles/mocks.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final family in ['Marianne', 'packages/flutter_dsfr/Marianne']) {
      final font = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        font.addFont(rootBundle.load('fonts/Marianne-$weight.otf'));
      }
      await font.load();
    }
  });

  final conflit = AutoInscriptionConflitHoraire(
    sessionId: '1',
    evenement: EvenementEnConflit(
      titre: 'Atelier CV',
      debut: DateTime(2042, 1, 1, 9),
      fin: DateTime(2042, 1, 1, 10),
    ),
  );

  Future<Store<AppState>> register(
    WidgetTester tester,
    Future<AutoInscriptionResult> response, {
    double textScale = 1,
    bool doubleTap = false,
  }) async {
    final repo = MockAutoInscriptionRepository();
    when(() => repo.inscrire(any(), '1')).thenAnswer((_) => response);
    final store = Store<AppState>(
      reducer,
      initialState: givenState().loggedInMiloUser().withSuccessSessionMiloDetails(
        estInscrit: false,
        autoinscription: true,
        nombreDePlacesRestantes: 4,
      ),
      middleware: [AutoInscriptionMiddleware(repo).call],
    );
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('fr', 'FR')],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => RendezvousDetailsPage.show(context, RendezvousStateSource.sessionMiloDetails, '1'),
                child: const Text('Ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    final button = tester.widget<DsfrButton>(find.widgetWithText(DsfrButton, Strings.autoInscriptionCta));
    await tester.tap(find.text(Strings.autoInscriptionCta));
    if (doubleTap) button.onPressed!();
    verify(() => repo.inscrire(any(), '1')).called(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    return store;
  }

  for (final brand in Brand.values) {
    group(brand.name, () {
      setUp(() => Brand.setBrand(brand));
      tearDown(() => Brand.setBrand(Brand.cej));

      testWidgets('un double tap suivi d’un conflit immédiat ramène au détail une seule fois', (tester) async {
        await register(tester, Future.value(conflit), doubleTap: true);
        expect(find.byType(Retry), findsNothing);
        await tester.pumpAndSettle();
        expect(find.byType(AutoInscriptionPage), findsNothing);
        expect(find.text(Strings.autoInscriptionConflitHoraireTitre).hitTestable(), findsOneWidget);
      });

      testWidgets('un conflit pendant le retour arrière laisse la fiche ouverte', (tester) async {
        final response = Completer<AutoInscriptionResult>();
        await register(tester, response.future);
        await tester.binding.handlePopRoute();
        await tester.pump();
        response.complete(conflit);
        await tester.pumpAndSettle();
        expect(find.byType(RendezvousDetailsPage), findsOneWidget);
        expect(find.text(Strings.autoInscriptionConflitHoraireTitre), findsOneWidget);
      });

      testWidgets('à 200 %, le conflit reçoit le focus et le lien ouvre l’agenda', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final focus = <int>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (message) async {
          if (message['type'] == 'focus') focus.add(message['nodeId'] as int);
          return null;
        });
        addTearDown(() => messenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, null));
        final response = Completer<AutoInscriptionResult>();
        final store = await register(tester, response.future, textScale: 2);
        response.complete(conflit);
        await tester.pump();
        expect(find.byType(Retry), findsNothing);
        await tester.pumpAndSettle();

        final title = find.text(Strings.autoInscriptionConflitHoraireTitre);
        expect(title.hitTestable(), findsOneWidget);
        final alert = tester.getSemantics(title);
        expect(alert.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
        expect(alert.label, contains('Atelier CV'));
        expect(focus, contains(alert.id));
        final link = find.byWidgetPredicate((w) => w is DsfrLink && w.label == Strings.voirMonAgenda);
        await tester.ensureVisible(link);
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(RegExp('Voir mon agenda')), findsOneWidget);
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(store.state.deepLinkState, isA<HandleDeepLinkState>());
        expect(store.state.autoInscriptionState, isA<AutoInscriptionNotInitializedState>());
        expect(find.byType(RendezvousDetailsPage), findsNothing);
      });

      testWidgets('une erreur de capacité reste sur la page d’inscription', (tester) async {
        await register(tester, Future.value(AutoInscriptionNombrePlacesInsuffisantes()));
        await tester.pumpAndSettle();
        expect(find.byType(Retry), findsOneWidget);
        expect(find.text(Strings.nombreDePlacesInssufisantesError), findsOneWidget);
      });

      testWidgets('une inscription réussie affiche la confirmation', (tester) async {
        await register(tester, Future.value(AutoInscriptionSuccess()));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text(Strings.autoInscriptionContent), findsOneWidget);
        await tester.tap(find.text(Strings.consulterAutresEvennements));
        await tester.pumpAndSettle();
        expect(find.byType(AutoInscriptionPage), findsNothing);
        expect(find.byType(RendezvousDetailsPage), findsNothing);
      });
    });
  }
}
