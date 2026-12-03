import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/mode_demo/mode_demo_files.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/poc_orientation/donnees_parcours.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/fiche_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/mes_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/resultat_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/test_intro_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_api_client.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/entree_parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/faits_metier.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/feuilles_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

import '../doubles/spies.dart';
import '../dsl/app_state_dsl.dart';

const _boulanger = RomeMetierResume(code: 'D1102', libelle: 'Boulanger / Boulangère', riasecMajeur: 'R');

// Les routes /referentiels/rome servies par les fichiers de la démo, comme dans l'app : aucun appel réseau.
void _romeDeLaDemo() {
  RomeApiClient.instance.utiliser(
    Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final contenu = File('assets/mode_demo/${getDemoFileName(options.path, '')}.json').readAsStringSync();
            handler.resolve(Response(requestOptions: options, data: jsonDecode(contenu)));
          },
        ),
      ),
  );
}

Future<void> _ouvrir(WidgetTester tester, Widget page, {bool demo = true, AppState? etat}) async {
  // Un écran de téléphone, pour que les écrans tiennent comme sur les maquettes.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final jeune = givenState().loggedInPoleEmploiUser();
  await tester.pumpWidget(
    StoreProvider<AppState>(
      store: StoreSpy.withState(etat ?? (demo ? jeune.withDemoMode() : jeune)),
      child: MaterialApp(home: page),
    ),
  );
  await tester.pumpAndSettle();
}

TestTuPreferes _apres(int choix) {
  var leTest = TestTuPreferes.nouveau();
  for (var i = 0; i < choix; i++) {
    leTest = leTest.repondre(ReponseDuel.premiere);
  }
  return leTest;
}

void main() {
  setUp(() {
    // rootBundle garde ses lectures d'un test à l'autre : on repart d'un cache vide.
    rootBundle.clear();
    MesPistes.instance.reinitialiser();
    MesPistes.instance.demarrerDemo();
    _romeDeLaDemo();
  });

  group('Le test', () {
    testWidgets('« C’est parti » ouvre le 1er choix ; un choix touché mène au suivant, et le test est gardé', (
      tester,
    ) async {
      await _ouvrir(tester, const TestIntroPage());
      expect(find.text(ParcoursMetiersTextes.introChoix), findsOneWidget);
      expect(find.text(ParcoursMetiersTextes.demoResultatDePaul), findsOneWidget);

      await tester.tap(find.text(ParcoursMetiersTextes.introCommencer));
      await tester.pumpAndSettle();
      expect(find.text(premierTour[0].premiere.texte), findsOneWidget);
      expect(find.text(premierTour[0].seconde.texte), findsOneWidget);

      await tester.tap(find.text(premierTour[0].premiere.texte));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text(premierTour[1].premiere.texte), findsOneWidget);
      expect(MesPistes.instance.value.testEnCours?.reponses, [ReponseDuel.premiere]);
    });

    testWidgets('hors démo, pas de raccourci vers le résultat de Paul', (tester) async {
      MesPistes.instance.reinitialiser();
      MesPistes.instance.utiliser(FlutterSecureStorageSpy(delay: Duration.zero));

      await _ouvrir(tester, const TestIntroPage(), demo: false);

      expect(find.text(ParcoursMetiersTextes.introCommencer), findsOneWidget);
      expect(find.text(ParcoursMetiersTextes.demoResultatDePaul), findsNothing);
    });

    testWidgets('démo : le résultat de Paul propose 6 métiers ; un cœur suffit pour continuer', (tester) async {
      await _ouvrir(tester, const TestIntroPage());

      await tester.tap(find.text(ParcoursMetiersTextes.demoResultatDePaul));
      await tester.pumpAndSettle();

      expect(find.byType(ResultatMetiersPage), findsOneWidget);
      final proposes = MesPistes.instance.value.ajouts;
      expect(proposes.length, 6);
      expect(proposes.every((ajout) => ajout.source == SourceAjout.test), isTrue);
      expect(find.text(ParcoursMetiersTextes.choisisAuMoinsUn), findsOneWidget);

      final premier = proposes.first.metier;
      await tester.tap(find.bySemanticsLabel(ParcoursMetiersTextes.coeur(premier.libelle)));
      await tester.pumpAndSettle();

      expect(MesPistes.instance.value.piste(premier.code)?.avis, AvisMetier.meTente);
      expect(find.text(ParcoursMetiersTextes.continuerAvec(1)), findsOneWidget);
    });
  });

  group('La fiche et Mes métiers', () {
    testWidgets('sur la fiche, « Ça me tente » garde le métier et montre « Par où commencer ? »', (tester) async {
      await _ouvrir(tester, const FicheMetierPage(metier: _boulanger));
      expect(find.text(ParcoursMetiersTextes.parOuCommencer), findsNothing);

      await tester.ensureVisible(find.text(ParcoursMetiersTextes.caMeTente));
      await tester.tap(find.text(ParcoursMetiersTextes.caMeTente));
      await tester.pumpAndSettle();

      expect(MesPistes.instance.value.piste('D1102')?.avis, AvisMetier.meTente);
      expect(find.text(ParcoursMetiersTextes.parOuCommencer), findsOneWidget);
    });

    testWidgets('dans Mes métiers, le cœur retire un métier, et « Annuler » le remet', (tester) async {
      MesPistes.instance.meTente(_boulanger);
      await _ouvrir(tester, const MesMetiersPage());
      expect(find.text(ParcoursMetiersTextes.ongletTentent(1)), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(ParcoursMetiersTextes.coeur(_boulanger.libelle)));
      await tester.pumpAndSettle();
      expect(MesPistes.instance.value.pistes, isEmpty);
      expect(find.text(ParcoursMetiersTextes.retire(_boulanger.libelle)), findsOneWidget);

      // Les liens DSFR écrivent leur libellé en texte enrichi, avec l'icône.
      await tester.tap(find.textContaining(ParcoursMetiersTextes.annuler, findRichText: true));
      await tester.pumpAndSettle();
      expect(MesPistes.instance.value.piste('D1102')?.avis, AvisMetier.meTente);
    });
  });

  testWidgets('l’entrée du parcours : la tuile du test, puis « En cours », puis « Mes métiers »', (tester) async {
    await _ouvrir(tester, const Scaffold(body: SingleChildScrollView(child: EntreeParcoursMetiers())));
    expect(find.text(ParcoursMetiersTextes.tuileTitre), findsOneWidget);
    // Les badges DSFR sont en capitales.
    expect(find.text(ParcoursMetiersTextes.tuileNouveau.toUpperCase()), findsOneWidget);

    MesPistes.instance.enregistrerTest(_apres(11));
    await tester.pumpAndSettle();
    expect(find.text(ParcoursMetiersTextes.tuileEnCours.toUpperCase()), findsOneWidget);
    expect(find.text(ParcoursMetiersTextes.tuileOuTuEnEs(12)), findsOneWidget);
    expect(find.text(ParcoursMetiersTextes.tuileEncore(2)), findsOneWidget);

    MesPistes.instance.enregistrerTest(null);
    MesPistes.instance.meTente(_boulanger);
    await tester.pumpAndSettle();
    expect(find.text(ParcoursMetiersTextes.mesMetiers), findsOneWidget);
    expect(find.text(ParcoursMetiersTextes.tuileTitre), findsNothing);
  });

  testWidgets('démo France Travail : l’accueil compte autant de métiers « à découvrir » que Mes métiers', (
    tester,
  ) async {
    // Le parcours France Travail fictif de Paul ajoute des métiers « à découvrir » : l'accueil les compte aussi.
    final etat = givenState().loggedInUser(loginMode: LoginMode.DEMO_PE).withDemoMode();
    MesPistes.instance.meTente(_boulanger);

    await _ouvrir(tester, const MesMetiersPage(), etat: etat);
    final onglet = tester.widget<Text>(find.textContaining('${ParcoursMetiersTextes.ongletADecouvrirSansNombre} · '));
    final dansMesMetiers = int.parse(onglet.data!.split(' · ').last);
    expect(dansMesMetiers, greaterThan(metiersATrier(etat, MesPistes.instance.value, null).length));

    await _ouvrir(
      tester,
      const Scaffold(body: SingleChildScrollView(child: EntreeParcoursMetiers())),
      etat: etat,
    );
    expect(tester.widget<LigneMesMetiers>(find.byType(LigneMesMetiers)).aDecouvrir, dansMesMetiers);
  });

  group('Petits éléments', () {
    testWidgets('la barre de progression prend toute la largeur et se remplit en bleu, sur toute sa hauteur', (
      tester,
    ) async {
      // Comme dans la tuile du test : une colonne alignée à gauche, qui laisse sa largeur libre à la barre.
      await _ouvrir(
        tester,
        const Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [BarreProgression(0.5)]),
            ),
          ),
        ),
      );

      final parties = find.descendant(of: find.byType(BarreProgression), matching: find.byType(ColoredBox));
      expect(tester.getSize(parties.first), const Size(200, 8));
      expect(tester.getSize(parties.last), const Size(100, 8));
    });

    testWidgets('le badge garde sa largeur : la durée tient à côté, sur la même ligne', (tester) async {
      await _ouvrir(
        tester,
        Scaffold(
          body: SingleChildScrollView(child: TuileTest(onTap: () {})),
        ),
      );

      final badge = tester.getRect(find.byType(BadgeParcours));
      final duree = tester.getRect(find.byType(TagParcours));
      expect(duree.left, greaterThan(badge.right));
      expect(duree.center.dy, moreOrLessEquals(badge.center.dy, epsilon: 1));
    });

    testWidgets('« Pourquoi ces métiers ? » : en gras, les familles citées dans le titre, égalité comprise', (
      tester,
    ) async {
      final profil = RiasecProfil.depuisScores({
        Riasec.investigateur: 7,
        Riasec.artiste: 5,
        Riasec.entreprenant: 5,
        Riasec.realiste: 4,
        Riasec.social: 2,
        Riasec.conventionnel: 1,
      });
      await _ouvrir(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => afficherPourquoiCesMetiers(context, profil),
              child: const Text('Pourquoi'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pourquoi'));
      await tester.pumpAndSettle();

      FontWeight? graisse(Riasec famille) => tester.widget<Text>(find.text(famille.nomJeune)).style?.fontWeight;
      expect(profil.dominants, [Riasec.investigateur, Riasec.artiste, Riasec.entreprenant]);
      for (final famille in profil.dominants) {
        expect(graisse(famille), FontWeight.w700, reason: famille.nomJeune);
      }
      expect(graisse(Riasec.realiste), isNot(FontWeight.w700));
    });

    test('les milliers sont séparés par une espace insécable visible', () {
      expect(nombreFrancais(1923), '1\u00a0923');
      expect(nombreFrancais(160), '160');
    });
  });
}
