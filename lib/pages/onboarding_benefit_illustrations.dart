import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/dsfr/emoji_tile.dart';
import 'package:pass_emploi_app/widgets/onboarding/onboarding_background.dart';

const _ink = DsfrColors.grey50;
const _blue = DsfrColors.blueFranceSun113;
const _card = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(12)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xffdddddd))),
  boxShadow: [onboardingShadow],
);

class OnboardingActions extends StatelessWidget {
  const OnboardingActions({super.key});

  @override
  Widget build(BuildContext context) {
    final tablet = MediaQuery.sizeOf(context).width >= 760;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    Widget card(String emoji, Color color, String label, double angle, double indent) {
      return Padding(
        padding: EdgeInsets.only(left: largeText ? 0 : indent),
        // TalkBack encadre toute la carte, sans superposer le cadre au texte incliné.
        child: Semantics(
          container: true,
          label: label,
          excludeSemantics: true,
          child: Transform.rotate(
            angle: largeText ? 0 : angle,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: largeText
                    ? double.infinity
                    : tablet
                    ? 310
                    : 274,
              ),
              padding: EdgeInsets.symmetric(horizontal: tablet ? 14 : 12, vertical: tablet ? 12 : 10),
              decoration: _card,
              child: Row(
                children: [
                  EmojiTile(emoji: emoji, backgroundColor: color, size: tablet ? 40 : 36, borderRadius: 8),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: tablet
                          ? const DsfrTextStyle.bodyMdMedium(color: _ink).copyWith(height: 1.4)
                          : const DsfrTextStyle.bodySmMedium(color: _ink).copyWith(height: 20 / 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: tablet ? 22 : 17,
      children: [
        card('🚗', const Color(0xfffff7da), Strings.onboardingPermis, .035, 1),
        card('🔎', DsfrColors.info950, Strings.onboardingMetier, -.026, tablet ? 24 : 44),
        card('📝', const Color(0xffe3fae8), Strings.onboardingCv, .017, 8),
      ],
    );
  }
}

class OnboardingAides extends StatelessWidget {
  const OnboardingAides({super.key});

  @override
  Widget build(BuildContext context) {
    const gap = 10.0;
    const tilePadding = EdgeInsets.symmetric(horizontal: 16, vertical: 14);
    const badgePadding = EdgeInsets.symmetric(horizontal: 8, vertical: 2);
    const labelStyle = DsfrTextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.bold, color: _ink);
    const badgeStyle = DsfrTextStyle(fontSize: 12, height: 1.5, fontWeight: FontWeight.w500, color: _blue);
    double textWidth(String text, TextStyle style) => TextPainter.computeWidth(
      text: TextSpan(
        text: text,
        style: MediaQuery.boldTextOf(context) ? style.copyWith(fontWeight: FontWeight.bold) : style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );

    // La grille tient tant que le libellé le plus long et la pastille tiennent sur une ligne.
    final labelWidth = textWidth(Strings.onboardingLogement, labelStyle);
    final badgeWidth = textWidth(Strings.onboardingAidesDisponibles, badgeStyle) + badgePadding.horizontal;
    final minWidth = tilePadding.horizontal + math.max(labelWidth, badgeWidth);

    Widget tile(String emoji, String label, Color color, double angle) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: angle == 0 ? 0 : 3),
        child: MergeSemantics(
          child: Transform.rotate(
            angle: angle,
            child: Container(
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
              padding: tilePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  MediaQuery.withNoTextScaling(
                    child: EmojiTile(emoji: emoji, backgroundColor: color, size: 36, emojiSize: 30),
                  ),
                  Text(label, style: labelStyle),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    padding: badgePadding,
                    child: Text(Strings.onboardingAidesDisponibles, style: badgeStyle),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final halfWidth = (constraints.maxWidth - gap) / 2;
        final twoColumns = halfWidth >= minWidth;
        final angle = twoColumns ? .035 : 0.0;
        final tiles = [
          tile('🏠', Strings.onboardingLogement, DsfrColors.greenBourgeon950, angle),
          tile('🚗', Strings.onboardingMobilite, DsfrColors.purpleGlycine950, 0),
          tile('🩺', Strings.onboardingSante, DsfrColors.purpleGlycine975, 0),
          tile('🍽️', Strings.onboardingRepas, DsfrColors.greenBourgeon975, -angle),
        ];
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles) SizedBox(width: twoColumns ? halfWidth : constraints.maxWidth, child: tile),
          ],
        );
      },
    );
  }
}

class OnboardingOffres extends StatelessWidget {
  const OnboardingOffres({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      image: true,
      label: Strings.onboardingOffresCarteA11y,
      excludeSemantics: true,
      child: _map(),
    );
  }

  Widget _map() {
    Widget pin(String emoji, String label) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [onboardingShadow],
        ),
        padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            EmojiTile(emoji: emoji, backgroundColor: DsfrColors.purpleGlycine950, size: 28),
            Flexible(
              child: Text(label, style: const DsfrTextStyle.bodySmBold(color: _ink)),
            ),
          ],
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: DsfrColors.greenBourgeon975,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [onboardingShadow],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: FractionallySizedBox(
              alignment: Alignment(-.08, 0),
              widthFactor: .04,
              child: ColoredBox(color: Colors.white),
            ),
          ),
          const Positioned.fill(
            child: Align(
              alignment: Alignment(.44, 0),
              child: ColoredBox(
                color: Colors.white,
                child: SizedBox(width: 8, height: double.infinity),
              ),
            ),
          ),
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0, -.26),
              child: Transform.rotate(
                angle: .21,
                child: const ColoredBox(
                  color: Colors.white,
                  child: SizedBox(width: double.infinity, height: 8),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: Align(
              alignment: Alignment(0, .11),
              child: ColoredBox(
                color: Colors.white,
                child: SizedBox(width: double.infinity, height: 14),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                pin('💼', Strings.onboardingCdi),
                const SizedBox(height: 8),
                // Peindre le cercle avant l'offre pour que celle-ci reste lisible sur une carte étroite.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  verticalDirection: VerticalDirection.up,
                  spacing: 16,
                  children: [
                    _position(),
                    Align(alignment: Alignment.centerRight, child: pin('🤝', Strings.onboardingAlternance)),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(padding: const EdgeInsets.only(left: 10), child: pin('📅', Strings.onboardingSalon)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _position() {
    return Padding(
      padding: const EdgeInsets.only(right: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                width: 110,
                height: 110,
                child: Image.asset(Drawables.onboardingPosition, excludeFromSemantics: true),
              ),
              SvgPicture.asset(Drawables.onboardingZone, width: 18, height: 18, excludeFromSemantics: true),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: _blue, borderRadius: BorderRadius.circular(8)),
            child: Text(Strings.onboardingToi, style: const DsfrTextStyle.bodyXsBold(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class OnboardingConseiller extends StatelessWidget {
  const OnboardingConseiller({super.key});

  @override
  Widget build(BuildContext context) {
    final textStyle = const DsfrTextStyle.bodySm(color: _ink).copyWith(height: 20 / 14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Row(
          spacing: 8,
          children: [
            const EmojiTile(emoji: '👩🏽‍💼', backgroundColor: DsfrColors.purpleGlycine950, size: 36, borderRadius: 18),
            Expanded(
              child: Text(
                Strings.onboardingConseillere,
                style: DsfrTextStyle.bodySmBold(
                  color: DsfrColorDecisions.textTitleGrey(context),
                ),
              ),
            ),
          ],
        ),
        Container(
          constraints: const BoxConstraints(maxWidth: 254),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: _card,
          child: Text(Strings.onboardingMessageConseillere, style: textStyle),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            decoration: const BoxDecoration(
              color: _blue,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(4),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Flexible(
                  child: Text(Strings.onboardingReponse, style: textStyle.copyWith(color: Colors.white)),
                ),
                MediaQuery.withNoTextScaling(
                  child: const EmojiTile(emoji: '👍', backgroundColor: _blue, size: 16, emojiSize: 14),
                ),
              ],
            ),
          ),
        ),
        Transform.rotate(
          angle: .026,
          child: Container(
            decoration: BoxDecoration(color: DsfrColors.greenBourgeon950, borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                MediaQuery.withNoTextScaling(
                  child: const EmojiTile(
                    emoji: '📅',
                    backgroundColor: DsfrColors.greenBourgeon950,
                    size: 24,
                    emojiSize: 20,
                  ),
                ),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Strings.onboardingJeudi, style: const DsfrTextStyle.bodySmBold(color: _ink)),
                      Text(Strings.onboardingAgenda, style: const DsfrTextStyle.bodyXs(color: _ink)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
