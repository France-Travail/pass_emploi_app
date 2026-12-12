import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';

/// Un point d'une image : rouge, vert, bleu et opacité, de 0 à 255.
typedef _Point = ({int r, int v, int b, int a});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Les six dessins de Lumo et le côté de leur cadre, en pixels.
  final dessins = <String, int>{
    for (final humeur in LumoHumeur.values) humeur.fichier: 64,
    LumoIcone.fichier24: 24,
    LumoIcone.fichier16: 16,
  };

  /// Charge le fichier comme le fait l'app (flutter_svg), puis le dessine à sa taille d'origine.
  Future<_Point Function(int x, int y)> dessiner(WidgetTester tester, String fichier, int cote) async {
    final octets = await tester.runAsync<ByteData?>(() async {
      final info = await vg.loadPicture(SvgAssetLoader(fichier), null);
      expect(info.size, Size.square(cote.toDouble()), reason: fichier);
      final image = await info.picture.toImage(cote, cote);
      final points = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      image.dispose();
      info.picture.dispose();
      return points;
    });
    expect(octets, isNotNull, reason: fichier);
    return (int x, int y) {
      final debut = (y * cote + x) * 4;
      return (
        r: octets!.getUint8(debut),
        v: octets.getUint8(debut + 1),
        b: octets.getUint8(debut + 2),
        a: octets.getUint8(debut + 3),
      );
    };
  }

  Future<void> afficher(WidgetTester tester, Widget dessin) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(children: [const Text('avant'), dessin, const Text('après')]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Une fois son fichier lu, flutter_svg met le dessin à l'échelle de son cadre ; avant, le cadre reste vide.
  Finder dessinCharge() => find.descendant(of: find.byType(SvgPicture), matching: find.byType(FittedBox));

  test('quatre humeurs et deux icônes : six fichiers', () {
    expect(dessins.keys, [
      'assets/poc_assistant/lumo/lumo_bonjour.svg',
      'assets/poc_assistant/lumo/lumo_cherche.svg',
      'assets/poc_assistant/lumo/lumo_trouve.svg',
      'assets/poc_assistant/lumo/lumo_rappel.svg',
      'assets/poc_assistant/lumo/lumo_icone_24.svg',
      'assets/poc_assistant/lumo/lumo_icone_16.svg',
    ]);
  });

  testWidgets('les six fichiers se chargent, et le corps de Lumo est peint avec son dégradé (linéaire)', (
    tester,
  ) async {
    for (final MapEntry(key: fichier, value: cote) in dessins.entries) {
      final point = await dessiner(tester, fichier, cote);
      final x = cote ~/ 2;

      // Entre les yeux et le haut du corps : le violet très clair du dégradé (#FCF6FF en haut, #D6B1F2 en bas).
      final front = point(x, cote * 28 ~/ 64);
      expect(front.a, 255, reason: fichier);
      expect(front.r, inInclusiveRange(225, 250), reason: fichier);
      expect(front.v, inInclusiveRange(205, 235), reason: fichier);
      expect(front.b, inInclusiveRange(240, 255), reason: fichier);

      // Un dégradé, pas un aplat : le haut du corps est plus clair que le bas.
      final haut = point(x, cote * 14 ~/ 64);
      final bas = point(x, cote * 54 ~/ 64);
      expect(haut.a, 255, reason: fichier);
      expect(bas.a, 255, reason: fichier);
      expect(haut.v - bas.v, greaterThan(30), reason: fichier);

      // Rien n'est peint hors du dessin : le coin bas gauche reste transparent.
      expect(point(0, cote - 1).a, 0, reason: fichier);
    }
  });

  testWidgets('« j’ai trouvé » : le halo jaune (dégradé radial, sous un clipPath) est peint autour de Lumo', (
    tester,
  ) async {
    // Entre l'étoile de gauche et le corps, à 25 px du centre du halo (rayon 31, #FFE58A qui s'efface vers le bord).
    final halo = (await dessiner(tester, LumoHumeur.trouve.fichier, 64))(17, 14);
    expect(halo.a, inInclusiveRange(20, 90));
    expect(halo.r, greaterThan(225));
    expect(halo.v, inInclusiveRange(195, 250));
    expect(halo.b, inInclusiveRange(95, 180));

    // Les autres humeurs n'ont pas de halo : au même endroit, rien.
    expect((await dessiner(tester, LumoHumeur.bonjour.fichier, 64))(17, 14).a, 0);
  });

  testWidgets('LumoMascotte : chaque humeur s’affiche, à la taille demandée (48 par défaut)', (tester) async {
    for (final humeur in LumoHumeur.values) {
      await afficher(tester, LumoMascotte(humeur: humeur));

      expect(tester.takeException(), isNull, reason: humeur.name);
      expect(dessinCharge(), findsOneWidget, reason: humeur.name);
      expect(tester.getSize(find.byType(LumoMascotte)), const Size.square(48), reason: humeur.name);
      expect(tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader, SvgAssetLoader(humeur.fichier));

      await afficher(tester, LumoMascotte(humeur: humeur, taille: 72));

      expect(dessinCharge(), findsOneWidget, reason: humeur.name);
      expect(tester.getSize(find.byType(LumoMascotte)), const Size.square(72), reason: humeur.name);
    }
  });

  testWidgets('LumoIcone : le dessin de 16 px sous 20 px, celui de 24 px à partir de 20 px', (tester) async {
    for (final (taille, fichier) in [
      (24.0, LumoIcone.fichier24),
      (20.0, LumoIcone.fichier24),
      (32.0, LumoIcone.fichier24),
      (16.0, LumoIcone.fichier16),
      (19.0, LumoIcone.fichier16),
    ]) {
      await afficher(tester, LumoIcone(taille: taille));

      expect(tester.takeException(), isNull, reason: '$taille');
      expect(dessinCharge(), findsOneWidget, reason: '$taille');
      expect(tester.getSize(find.byType(LumoIcone)), Size.square(taille));
      expect(
        tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader,
        SvgAssetLoader(fichier),
        reason: '$taille',
      );
    }

    // Sans taille : 24 px, celle de l'onglet du bas.
    await afficher(tester, const LumoIcone());
    expect(tester.getSize(find.byType(LumoIcone)), const Size.square(24));
  });

  testWidgets('A11y : Lumo est décoratif, le lecteur d’écran ne restitue aucune image', (tester) async {
    final semantics = tester.ensureSemantics();
    await afficher(
      tester,
      const Row(
        children: [
          LumoMascotte(humeur: LumoHumeur.rappel),
          LumoIcone(),
        ],
      ),
    );

    expect(dessinCharge(), findsNWidgets(2));
    expect(find.semantics.byPredicate((noeud) => noeud.getSemanticsData().flagsCollection.isImage), findsNothing);
    expect(find.bySemanticsLabel('avant'), findsOneWidget);
    semantics.dispose();
  });
}
