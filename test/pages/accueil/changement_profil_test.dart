import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/pages/accueil/accueil_page.dart';
import 'package:pass_emploi_app/redux/app_reducer.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:redux/redux.dart';

import '../../dsl/app_state_dsl.dart';

void main() {
  const candidat = Accompagnement.ftEspaceCandidat;
  const demandeur = Accompagnement.ftDemandeurDEmploi;

  Future<Store<AppState>> accueil(
    WidgetTester tester, {
    Accompagnement profil = candidat,
    bool avecPlan = true,
    double scale = 1,
    bool passEmploi = false,
  }) async {
    final initial = (passEmploi ? givenPassEmploiState() : givenState()).loggedInUser(
      loginMode: LoginMode.POLE_EMPLOI,
      accompagnement: profil,
    );
    final state = avecPlan
        ? initial.withPlanActionFonctionnalite().withActionPlanEmpty()
        : initial.withAccueilFailure();
    final store = Store<AppState>(reducer, initialState: state);
    await tester.pumpWidget(
      StoreProvider<AppState>(
        store: store,
        child: MaterialApp(
          builder: (context, child) => MediaQuery.withClampedTextScaling(minScaleFactor: scale, child: child!),
          home: AccueilPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(Strings.changementProfilDetails), findsNothing);
    return store;
  }

  Future<void> transition(WidgetTester tester, Store<AppState> store, Accompagnement profil) async {
    final user = store.state.user()!;
    store.dispatch(UserProfileChangedAction(user, user.copyWith(accompagnement: profil)));
    await tester.pumpAndSettle();
  }

  Future<void> ouvrirDetails(WidgetTester tester) async {
    final lien = find.text(Strings.changementProfilDetails);
    await tester.ensureVisible(lien);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(lien).getSemanticsData().flagsCollection.isLink, isTrue);
    await tester.tap(lien);
    await tester.pumpAndSettle();
    expect(tester.widget<Tracker>(find.byType(Tracker)).tracking, AnalyticsScreenNames.changementProfil);
    expect(tester.getSemantics(find.text(Strings.changementProfilTitre)).headingLevel, 1);
    expect(tester.getSemantics(find.text(Strings.changementProfilDetails)).headingLevel, 2);
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('bandeaux, détail et navigation dans les deux sens sur petit écran ×$scale', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await accueil(tester, scale: scale);

      await transition(tester, store, demandeur);
      final annonce = tester.getSemantics(find.text(Strings.changementProfilInscrit));
      expect(annonce.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      expect(annonce.label, contains(Strings.changementProfilInscritDescription));
      await ouvrirDetails(tester);
      expect(store.state.showProfileChange, isFalse);
      expect(find.text(Strings.changementProfilDemandeur), findsOneWidget);
      for (final item in Strings.changementProfilDemandeurListe) {
        final texte = find.text(item);
        await tester.ensureVisible(texte);
        await tester.pumpAndSettle();
        expect(tester.getSemantics(texte).getSemanticsData().role, SemanticsRole.listItem);
      }
      final agenda = find.text(Strings.actionPlanDeclarationVoirAgenda);
      await tester.ensureVisible(agenda);
      await tester.pumpAndSettle();
      await tester.tap(agenda);
      await tester.pumpAndSettle();
      final lien = store.state.deepLinkState as HandleDeepLinkState;
      expect(lien.deepLink, isA<MonSuiviDeepLink>());
      expect(lien.origin, DeepLinkOrigin.inAppNavigation);
      expect(find.text(Strings.changementProfilDetails), findsNothing);

      await transition(tester, store, candidat);
      expect(find.text(Strings.changementProfilNonInscrit), findsOneWidget);
      expect(find.text(Strings.changementProfilNonInscritDescription), findsOneWidget);
      await ouvrirDetails(tester);
      expect(find.text(Strings.changementProfilCandidat), findsOneWidget);
      expect(find.text(Strings.actionPlanDeclarationVoirAgenda), findsNothing);
      for (final item in Strings.changementProfilCandidatListe) {
        await tester.ensureVisible(find.text(item));
        await tester.pumpAndSettle();
        expect(find.text(item).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.bySemanticsLabel(Strings.back));
      await tester.pumpAndSettle();
      expect(find.text(Strings.changementProfilDetails), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('la fermeture sans lecture masque le bandeau même sans plan, jusqu’au prochain changement', (
    tester,
  ) async {
    final store = await accueil(tester, avecPlan: false);
    await transition(tester, store, demandeur);
    await tester.tap(find.bySemanticsLabel(Strings.changementProfilFermer));
    await tester.pumpAndSettle();
    expect(store.state.showProfileChange, isFalse);
    expect(find.text(Strings.changementProfilDetails), findsNothing);
    await transition(tester, store, candidat);
    expect(find.text(Strings.changementProfilNonInscrit), findsOneWidget);
  });

  testWidgets('le détail disparaît si la situation change pendant sa lecture', (tester) async {
    final store = await accueil(tester);
    await transition(tester, store, demandeur);
    await ouvrirDetails(tester);
    await transition(tester, store, candidat);
    expect(find.text(Strings.changementProfilTitre), findsNothing);
    expect(find.text(Strings.changementProfilNonInscrit), findsOneWidget);
  });

  testWidgets('une nouvelle connexion avec la même situation ferme le détail précédent', (tester) async {
    final store = await accueil(tester);
    await transition(tester, store, demandeur);
    await ouvrirDetails(tester);
    store.dispatch(LoginSuccessAction(store.state.user()!.copyWith(id: 'autre')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.changementProfilTitre), findsNothing);
    expect(find.text(Strings.changementProfilDetails), findsNothing);
  });

  testWidgets('pass emploi ne présente pas le bandeau', (tester) async {
    final store = await accueil(tester, passEmploi: true);
    await transition(tester, store, demandeur);
    expect(find.text(Strings.changementProfilDetails), findsNothing);
  });
}
