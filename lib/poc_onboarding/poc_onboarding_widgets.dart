import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/dsfr/emoji_tile.dart';

// Éléments communs aux écrans du POC (maquette Figma POC-DSFR, page « POC questionnaire »).

/// Formes décoratives de la maquette, dans les couleurs 1jeune1solution du DSFR (glycine 850, bourgeon 925).
/// Jamais sous un texte, jamais lues par le lecteur d'écran.
enum PocDeco {
  points('deco_points.svg', 72, 32),
  pointsLigne('deco_points_ligne.svg', 64, 4),
  vague('deco_vague_glycine_850.svg', 200, 32),
  hachures('deco_hachures_glycine_850.svg', 40, 90),
  formeRosePetite('deco_forme_glycine_850_petite.svg', 170, 150),
  formeRoseGrande('deco_forme_glycine_850_grande.svg', 230, 210),
  formeVertePetite('deco_forme_bourgeon_925_petite.svg', 170, 150),
  formeVerteGrande('deco_forme_bourgeon_925_grande.svg', 230, 210),
  position('carte_position.svg', 18, 18);

  const PocDeco(this.fichier, this.largeur, this.hauteur);

  final String fichier;
  final double largeur;
  final double hauteur;
}

class PocDecoImage extends StatelessWidget {
  const PocDecoImage(this.deco, {super.key});

  final PocDeco deco;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SvgPicture.asset(
          'assets/poc_onboarding/${deco.fichier}',
          width: deco.largeur,
          height: deco.hauteur,
        ),
      ),
    );
  }
}

/// Grande forme du coin haut droit (230 × 210 dans la maquette, à 56 px au-dessus de l'écran).
class PocFormeHautDroite extends StatelessWidget {
  const PocFormeHautDroite(this.deco, {super.key});

  final PocDeco deco;

  @override
  Widget build(BuildContext context) => Positioned(right: -72, top: -56, child: PocDecoImage(deco));
}

/// Logo de la page de connexion (maquette « L - Login · Choisis un compte », 411:18574) : le nom en 24 px, sur le
/// zigzag vert de l'écran de démarrage (même fichier, à la moitié de sa taille : 158 × 21), incliné de 5°.
class PocLogoMarque extends StatelessWidget {
  const PocLogoMarque({super.key});

  // Maquette : logo de 56 px de haut, texte à 7,67 px du haut, centre du zigzag incliné à 38,58 px du haut.
  static const _hauteur = 56.0;
  static const _hautDuTexte = 7.67;
  static const _hautDuZigzag = 38.58 - 21 / 2;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _hauteur,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: _hautDuZigzag,
            child: Transform.rotate(
              angle: -5 * math.pi / 180,
              child: ExcludeSemantics(
                child: SvgPicture.asset('assets/splash_zigzag_cej.svg', width: 158, height: 21),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: _hautDuTexte),
            child: Text(
              PocOnboardingTextes.marque,
              // Lu « 1jeune 1solution », comme le logo de l'écran de démarrage.
              semanticsLabel: Strings.splashAppName,
              style: DsfrTextStyle.headline3(color: DsfrColorDecisions.textTitleGrey(context))
                  .copyWith(height: 28 / 24),
            ),
          ),
        ],
      ),
    );
  }
}

/// Titre de la maquette : la fin est surlignée au vert 1jeune1solution (bourgeon 925), comme au marqueur.
/// [debut] finit par un retour à la ligne quand le surlignage commence une nouvelle ligne.
class PocTitreSurligne extends StatelessWidget {
  const PocTitreSurligne({
    super.key,
    required this.debut,
    required this.surligne,
    this.fontSize = 34,
    this.lineHeight = 40,
    this.titleKey,
  });

  final String debut;
  final String surligne;
  final double fontSize;
  final double lineHeight;
  final GlobalKey? titleKey;

  @override
  Widget build(BuildContext context) {
    final style = DsfrTextStyle.headline1(
      color: DsfrColorDecisions.textTitleGrey(context),
    ).copyWith(fontSize: fontSize, height: lineHeight / fontSize);
    return Semantics(
      key: titleKey,
      headingLevel: 1,
      label: '${debut.replaceAll('\n', ' ')}${surligne.replaceAll('\n', ' ')}',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: debut),
            // Espaces insécables : la marge du surlignage de la maquette (6 px de chaque côté), sur chaque ligne.
            TextSpan(
              text: surligne.split('\n').map((ligne) => ' $ligne ').join('\n'),
              style: TextStyle(
                color: DsfrColors.grey50,
                backgroundColor: DsfrColors.greenBourgeon925,
              ),
            ),
          ],
        ),
        style: style,
      ),
    );
  }
}

/// Carte de suggestion inclinée de la maquette (« Carte piste ») : illustration seulement.
class PocCarteSuggestion extends StatelessWidget {
  const PocCarteSuggestion({
    super.key,
    required this.emoji,
    required this.couleurEmoji,
    required this.texte,
    required this.angleDegres,
  });

  final String emoji;
  final Color couleurEmoji;
  final String texte;
  final double angleDegres;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleDegres * math.pi / 180,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
          border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [PocOmbre.carte],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmojiTile(emoji: emoji, backgroundColor: couleurEmoji, size: 36, emojiSize: 18, borderRadius: 8),
              const SizedBox(width: 12),
              // 200 px dans la maquette ; moins sur un petit écran ou avec un texte agrandi.
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: Text(
                    texte,
                    style: DsfrTextStyle.bodySmMedium(
                      color: DsfrColorDecisions.textTitleGrey(context),
                    ).copyWith(height: 20 / 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

abstract final class PocOmbre {
  // $shadow de la maquette : 0 4 12 rgba(0, 0, 77, 0.12).
  static const carte = BoxShadow(color: Color(0x1F00004D), offset: Offset(0, 4), blurRadius: 12);
}

class PocSuggestionIllustree {
  const PocSuggestionIllustree(this.emoji, this.couleur, this.texte);

  final String emoji;
  final Color couleur;
  final String texte;
}

/// Les 3 cartes inclinées de la maquette, décalées comme dans « Exemples de pistes ».
class PocCartesSuggestions extends StatelessWidget {
  const PocCartesSuggestions({super.key, required this.suggestions});

  final List<PocSuggestionIllustree> suggestions;

  static const _decalages = [0.0, 44.0, 8.0];
  static const _angles = [2.0, -1.5, 1.0];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < suggestions.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Padding(
              padding: EdgeInsets.only(left: _decalages[i % _decalages.length], top: 6, bottom: 6),
              child: PocCarteSuggestion(
                emoji: suggestions[i].emoji,
                couleurEmoji: suggestions[i].couleur,
                texte: suggestions[i].texte,
                angleDegres: _angles[i % _angles.length],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Illustration entourée des petites formes de la maquette : hachures à gauche, forme à droite, points et vague
/// dessous. Les positions reprennent celles de la maquette, comptées depuis le coin haut gauche de l'illustration.
class PocIllustrationDecoree extends StatelessWidget {
  const PocIllustrationDecoree({
    super.key,
    required this.illustration,
    required this.formePetite,
    this.avecHachures = true,
    this.avecVague = true,
  });

  final Widget illustration;
  final PocDeco formePetite;
  final bool avecHachures;
  final bool avecVague;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (avecHachures) const Positioned(left: -24, top: 62, child: PocDecoImage(PocDeco.hachures)),
        Positioned(left: 256, top: 152, child: PocDecoImage(formePetite)),
        const Positioned(left: 4, bottom: -78, child: PocDecoImage(PocDeco.points)),
        if (avecVague) const Positioned(left: 126, bottom: -78, child: PocDecoImage(PocDeco.vague)),
        illustration,
      ],
    );
  }
}

/// Indicateur de pages du carrousel : la page en cours est un trait de 24 px, les autres des points de 10 px.
class PocIndicateurPages extends StatelessWidget {
  const PocIndicateurPages({super.key, required this.pageCourante, required this.nombreDePages});

  final int pageCourante;
  final int nombreDePages;

  @override
  Widget build(BuildContext context) {
    final actif = DsfrColorDecisions.backgroundActionHighBlueFrance(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(nombreDePages, (i) {
        final estActif = i == pageCourante;
        return AnimatedContainer(
          duration: AnimationDurations.fast,
          width: estActif ? 24 : 10,
          height: 10,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: estActif ? actif : actif.withValues(alpha: 0.4),
          ),
        );
      }),
    );
  }
}

/// Badge DSFR qui rapetisse au lieu de déborder : le badge de flutter_dsfr ne passe pas à la ligne (le DSFR le
/// tronque), et « Indispensable pour tes suggestions » ne tient pas sur un petit écran ou avec un texte agrandi.
class PocBadge extends StatelessWidget {
  const PocBadge(this.badge, {super.key, this.alignment = Alignment.centerLeft});

  final DsfrBadge badge;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: badge);
  }
}

/// Encart DSFR « mise en avant » sans barre, sur fond glycine 975 comme dans la maquette (« Comment ça marche »).
class PocEncart extends StatelessWidget {
  const PocEncart({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColors.purpleGlycine975,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: child,
      ),
    );
  }
}
