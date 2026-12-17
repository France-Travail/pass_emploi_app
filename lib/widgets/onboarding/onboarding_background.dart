import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/ui/drawables.dart';

/// Les motifs occupent les bords de la zone sûre, indépendamment du contenu défilant.
class OnboardingBackground extends StatelessWidget {
  const OnboardingBackground({
    super.key,
    required this.child,
    this.inverted = false,
    this.simplified = false,
    this.low = false,
    this.tablet = false,
    this.behindText = false,
    this.footerClearance = 0,
    this.inlinePatterns = false,
  });

  final Widget child;
  final bool inverted;
  final bool simplified;
  final bool low;
  final bool tablet;
  final bool behindText;
  final double footerClearance;
  final bool inlinePatterns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final compact = height < 670 || MediaQuery.textScalerOf(context).scale(16) > 18;
        final (points, hatch, shape) = switch ((tablet, low)) {
          (true, _) => (.61, .30, .49),
          (_, true) => (.81, .57, .67),
          _ => (.72, .445, .56),
        };
        // Le pied opaque du carrousel ne doit pas couper les motifs sur les écrans courts.
        final lowerEdge = height - footerClearance;
        final pointsTop = math.min(height * points, lowerEdge - 32);
        final shapeTop = math.min(height * shape, lowerEdge - 150);
        final top = inverted ? Drawables.onboardingHautRose : Drawables.onboardingHautVert;
        final bottom = inverted ? Drawables.onboardingBasVert : Drawables.onboardingBasRose;
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: IgnorePointer(
                // A11y : le décor doit rester discret sous le texte agrandi ou défilant.
                child: Opacity(
                  opacity: dark || compact ? .14 : 1,
                  child: Stack(
                    children: [
                      Positioned(top: tablet ? -86 : -100, right: -72, child: SvgPicture.asset(top)),
                      if (!simplified)
                        Positioned(
                          top: height * hatch,
                          left: 0,
                          child: SvgPicture.asset(Drawables.onboardingHachures),
                        ),
                      if (!inlinePatterns)
                        Positioned(
                          top: pointsTop,
                          left: 0,
                          right: 0,
                          child: OnboardingPatterns(
                            tablet: tablet,
                            waveOffset: tablet ? height * .04 : 0,
                            simplified: simplified,
                            behindText: behindText,
                          ),
                        ),
                      Positioned(
                        right: tablet ? -70 : -60,
                        top: shapeTop,
                        child: SvgPicture.asset(bottom),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            child,
          ],
        );
      },
    );
  }
}

/// Sur la promesse, la frise suit le dernier paragraphe, quelle que soit sa hauteur.
class OnboardingPatterns extends StatelessWidget {
  const OnboardingPatterns({
    super.key,
    this.tablet = false,
    this.waveOffset = 0,
    this.simplified = false,
    this.behindText = false,
  });

  final bool tablet;
  final double waveOffset;
  final bool simplified;
  final bool behindText;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.only(left: tablet ? 65 : 28, right: tablet ? 73 : 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Opacity(
              opacity: behindText ? .12 : 1,
              child: SvgPicture.asset(Drawables.onboardingPoints),
            ),
            if (!simplified)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(top: waveOffset),
                  child: SvgPicture.asset(Drawables.onboardingVague),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

const onboardingShadow = BoxShadow(color: Color(0x1f00004d), offset: Offset(0, 4), blurRadius: 12);

/// Le surlignage accompagne chaque ligne sans réduire la taille du texte.
class OnboardingTitle extends StatelessWidget {
  const OnboardingTitle({
    super.key,
    required this.title,
    required this.highlight,
    this.tablet = false,
    this.promise = false,
  });

  final String title;
  final String highlight;
  final bool tablet;
  final bool promise;

  @override
  Widget build(BuildContext context) {
    final (fontSize, lineHeight) = switch ((tablet, promise)) {
      (true, _) => (46.0, 54),
      (_, true) => (30.0, 38),
      _ => (34.0, 40),
    };
    final style = DsfrTextStyle.headline1(color: DsfrColorDecisions.textTitleGrey(context))
        .copyWith(fontSize: fontSize, height: lineHeight / fontSize);
    return Semantics(
      headingLevel: promise ? 1 : 2,
      label: '$title $highlight'.replaceAll('\n', ' '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: style),
          const SizedBox(height: 2),
          for (final line in highlight.split('\n'))
            Container(
              color: DsfrColors.greenBourgeon925,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(line, style: style.copyWith(color: DsfrColors.grey50)),
            ),
        ],
      ),
    );
  }
}
