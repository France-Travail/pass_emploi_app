import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class OrientationEntryTile extends StatelessWidget {
  const OrientationEntryTile({super.key, required this.entryPoint});

  final OrientationEntryPoint entryPoint;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(4);
    // A11y : un seul nœud bouton, lu dans l'ordre visuel (badge, titre, sous-titre).
    return Semantics(
      container: true,
      button: true,
      label: [
        Strings.newPillule,
        Strings.orientationEntryTileTitle,
        Strings.orientationEntryTileSubtitle,
      ].join(', '),
      onTap: () => _onTap(context),
      excludeSemantics: true,
      // A11y 2.3 : contour de focus DSFR à la place du voile gris ; le Focus englobant signale celui de l'InkWell.
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        child: Builder(
          builder: (context) => DsfrFocusWidget(
            isFocused: Focus.of(context).hasFocus,
            borderRadius: borderRadius,
            child: Material(
              color: _backgroundColor(context),
              borderRadius: borderRadius,
              child: InkWell(
                onTap: () => _onTap(context),
                borderRadius: borderRadius,
                focusColor: DsfrColorDecisions.backgroundTransparent(context),
                child: Padding(
                  padding: const EdgeInsets.all(Margins.spacing_base),
                  child: _largeText(context) ? const _LargeTextContent() : const _Content(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onTap(BuildContext context) {
    OrientationTrackingEvent.tuile(entryPoint).send();
    Navigator.of(context).push(OrientationQuestionsPage.route());
  }
}

// À 200 %, le badge DSFR (une Row sans Flexible) déborde à côté de l'icône : il passe sur sa propre ligne.
bool _largeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(16) > 20;

Color _backgroundColor(BuildContext context) {
  return DsfrColorDecisions.isLightMode(context) ? DsfrColors.greenMenthe975 : DsfrColors.greenMenthe125;
}

class _Content extends StatelessWidget {
  const _Content();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _CompassIcon(),
        const SizedBox(width: Margins.spacing_base),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _NewBadge(),
              const SizedBox(height: Margins.spacing_s),
              const _Texts(),
            ],
          ),
        ),
        const SizedBox(width: Margins.spacing_s),
        const _Chevron(),
      ],
    );
  }
}

class _LargeTextContent extends StatelessWidget {
  const _LargeTextContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _NewBadge(),
        const SizedBox(height: Margins.spacing_s),
        Row(
          children: [
            const Expanded(child: _Texts()),
            const SizedBox(width: Margins.spacing_s),
            const _Chevron(),
          ],
        ),
      ],
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) {
    return DsfrBadge(
      label: Strings.newPillule,
      type: DsfrBadgeType.news,
      size: DsfrComponentSize.sm,
      withIcon: true,
    );
  }
}

class _Texts extends StatelessWidget {
  const _Texts();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Strings.orientationEntryTileTitle,
          style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
        ),
        Text(
          Strings.orientationEntryTileSubtitle,
          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textTitleGrey(context)),
        ),
      ],
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return Icon(
      DsfrIcons.systemArrowRightSLine,
      color: DsfrColorDecisions.textTitleBlueFrance(context),
      size: 16,
    );
  }
}

class _CompassIcon extends StatelessWidget {
  const _CompassIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: BoxShape.circle,
      ),
      child: Icon(
        DsfrIcons.mapCompass3Line,
        color: DsfrColorDecisions.textActionHighBlueFrance(context),
        size: 24,
      ),
    );
  }
}
