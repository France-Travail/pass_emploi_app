import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pass_emploi_app/features/accueil/accueil_actions.dart';
import 'package:pass_emploi_app/features/fonctionnalites/fonctionnalites_actions.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/profile_change_middleware.dart';
import 'package:pass_emploi_app/features/session_milo_details/session_milo_details_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/accueil/accueil.dart';
import 'package:pass_emploi_app/pages/accueil/accueil_page.dart';
import 'package:pass_emploi_app/pages/accueil/invite/rappel_rendezvous_tile.dart';
import 'package:pass_emploi_app/pages/rendezvous/rendezvous_details_page.dart';
import 'package:pass_emploi_app/presentation/accueil/rappel_rendezvous_view_model.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_state_source.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_store_extension.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/profile_change_repository.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/cards/rendezvous_card.dart';
import 'package:redux/redux.dart';

import '../../../doubles/fixtures.dart';
import '../../../doubles/spies.dart';
import '../../../dsl/app_state_dsl.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));
  for (final cej in [true, false]) {
    testWidgets('demande et affiche le rappel une seule fois avec le plan (CEJ = $cej)', (tester) async {
      final state = cej ? givenState(configuration()).loggedInMiloUser() : givenPassEmploiState();
      final requests = <Object>[];
      final store = Store<AppState>(
        reducer,
        initialState: state.withPlanActionFonctionnalite(),
        middleware: [
          (store, action, next) {
            if (action is AccueilRappelRequestAction || action is AccueilRequestAction) requests.add(action as Object);
            next(action);
          },
        ],
      );
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: MaterialApp(home: AccueilPage()),
        ),
      );
      expect(requests, cej ? [isA<AccueilRappelRequestAction>()] : isEmpty);
      expect(find.byType(RappelRendezvousTile), findsNothing);
      store.dispatch(
        AccueilSuccessAction(
          Accueil(
            prochainRendezVous: mockRendezvous(date: DateTime(2100), title: 'Rendez-vous'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RappelRendezvousTile), cej ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('ouvre la session Milo et charge son détail avec son identifiant', (tester) async {
    final session = mockSessionMilo(id: 'atelier-cv', dateDeDebut: DateTime(2100));
    final state = givenState(configuration())
        .loggedInMiloUser()
        .withPlanActionFonctionnalite()
        .withAccueilMiloSuccess(Accueil(prochaineSessionMilo: session));
    final requests = <String>[];
    final store = Store<AppState>(
      reducer,
      initialState: state,
      middleware: [
        (store, action, next) {
          if (action is SessionMiloDetailsRequestAction) {
            requests.add(action.sessionId);
            store.dispatch(SessionMiloDetailsLoadingAction());
          }
          next(action);
        },
      ],
    );
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(home: AccueilPage()),
      ),
    );
    expect(requests, isEmpty);
    await tester.tap(find.byType(RappelRendezvousTile));
    await tester.pump();
    expect(find.byType(RendezvousDetailsPage), findsOneWidget);
    expect(requests, ['atelier-cv']);
    store.dispatch(SessionMiloDetailsSuccessAction(mockSessionMiloDetails(id: session.id)));
    await tester.pumpAndSettle();
    expect(find.byType(RendezvousDetailsPage), findsOneWidget);
    final user = store.state.user()!;
    store.dispatch(UserProfileChangedAction(user, user.copyWith(accompagnement: Accompagnement.ftEspaceCandidat)));
    await tester.pumpAndSettle();
    expect(store.getRendezvousIfLoaded(RendezvousStateSource.sessionMiloDetails, session.id), isNull);
    expect(find.byType(RendezvousDetailsPage), findsNothing);
  });

  for (final avecPlan in [true, false]) {
    testWidgets(
      'Accueil avec plan = $avecPlan, actualise la fiche du même rendez-vous et la ferme si un autre le remplace',
      (tester) async {
        Accueil accueil(String id, String title) => Accueil(
          prochainRendezVous: mockRendezvous(id: id, date: DateTime(2100), title: title),
        );
        final initial = givenState(configuration()).loggedInMiloUser();
        final state = (avecPlan ? initial.withPlanActionFonctionnalite() : initial).withAccueilMiloSuccess(
          accueil('a', 'Entretien'),
        );
        final store = Store<AppState>(reducer, initialState: state);
        await tester.pumpWidget(
          StoreProvider<AppState>(
            store: store,
            child: MaterialApp(home: AccueilPage()),
          ),
        );
        final carte = avecPlan ? find.byType(RappelRendezvousTile) : find.byType(RendezvousCard);
        await tester.ensureVisible(carte);
        await tester.tap(carte);
        await tester.pumpAndSettle();
        store.dispatch(AccueilSuccessAction(accueil('a', 'Nouvel intitulé')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: find.byType(RendezvousDetailsPage), matching: find.text('Nouvel intitulé')),
          findsOneWidget,
        );
        store.dispatch(AccueilSuccessAction(accueil('b', 'Autre rendez-vous')));
        await tester.pumpAndSettle();
        expect(find.byType(RendezvousDetailsPage), findsNothing);
        expect(carte, findsOneWidget);
      },
    );
  }
  for (final cause in ['changement de profil', 'retrait du plan', 'rechargement']) {
    testWidgets('le détail du rappel se ferme lors du $cause', (tester) async {
      final rdv = mockRendezvous(id: 'a', date: DateTime(2100), title: 'Rendez-vous');
      final state = givenState(configuration())
          .loggedInPoleEmploiUser()
          .withPlanActionFonctionnalite()
          .withAccueilMiloSuccess(Accueil(prochainRendezVous: rdv));
      final repository = ProfileChangeRepository(FlutterSecureStorageSpy(delay: Duration.zero));
      final store = Store<AppState>(
        reducer,
        initialState: state,
        middleware: [ProfileChangeMiddleware(repository).call],
      );
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: store,
          child: MaterialApp(home: AccueilPage()),
        ),
      );
      await tester.tap(find.byType(RappelRendezvousTile));
      await tester.pumpAndSettle();
      expect(find.byType(RendezvousDetailsPage), findsOneWidget);
      final owner = store.state.user()!;
      switch (cause) {
        case 'changement de profil':
          store.dispatch(
            UserProfileChangedAction(owner, owner.copyWith(accompagnement: Accompagnement.ftEspaceCandidat)),
          );
        case 'retrait du plan':
          store.dispatch(FonctionnalitesSuccessAction({}));
          store.dispatch(AccueilLoadingAction());
          store.dispatch(AccueilSuccessAction(Accueil()));
        default:
          store.dispatch(AccueilLoadingAction());
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(RendezvousDetailsPage), findsNothing);
      expect(find.byType(RappelRendezvousTile), findsNothing);
    });
  }

  testWidgets('annonce le rappel dans un seul bouton à 200 % sur petit écran', (tester) async {
    final rdv = mockRendezvous(date: DateTime(2030, 9, 25, 14, 30), title: 'Point mensuel', organism: 'Mission Locale');
    final state = givenState(configuration())
        .loggedInMiloUser()
        .withPlanActionFonctionnalite()
        .withAccueilMiloSuccess(Accueil(prochainRendezVous: rdv));
    final rappel = RappelRendezvousViewModel.create(state)!;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 288,
              child: SingleChildScrollView(child: RappelRendezvousTile(rappel)),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomLeft(find.text('25')).dy,
      lessThan(tester.getTopLeft(find.text(Strings.accueilRendezvousSection)).dy),
    );
    expect(find.text('14h30 · Mission Locale'), findsOneWidget);
    final button = find.bySemanticsLabel(RegExp(Strings.accueilRendezvousSection));
    expect(button, findsOneWidget);
    expect(
      tester.getSemantics(button),
      matchesSemantics(
        label: 'Ton prochain rendez-vous. Point mensuel. mercredi 25 septembre. 14 heures 30. Mission Locale',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });
}
