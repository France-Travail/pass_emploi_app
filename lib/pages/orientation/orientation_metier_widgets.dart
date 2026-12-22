import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/ui/app_colors.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/a11y_bullet_list.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';

class OrientationMetierCard extends StatelessWidget {
  const OrientationMetierCard({super.key, required this.metier, required this.onDetail, required this.autoFocus});

  final OrientationMetierViewModel metier;
  final bool autoFocus;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(4);
    final isCompact = isOrientationCompactLayout(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isCompact) const OrientationMetierIllustration(height: 120),
        Padding(
          padding: const EdgeInsets.all(Margins.spacing_base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (metier.chipsCarte.isNotEmpty) ...[
                OrientationContextesChips(contextes: metier.chipsCarte),
                const SizedBox(height: Margins.spacing_s),
              ],
              OrientationRaisons(raisons: metier.raisons),
              const SizedBox(height: Margins.spacing_s),
              OrientationMetierTitle(libelle: metier.libelle, autoFocus: autoFocus),
              if (metier.activitesCarte.isNotEmpty) ...[
                const SizedBox(height: Margins.spacing_base),
                const OrientationSectionTitle(Strings.orientationQuotidien),
                const SizedBox(height: Margins.spacing_s),
                A11yBulletList(items: metier.activitesCarte),
              ] else if (metier.accroche case final accroche?) ...[
                const SizedBox(height: Margins.spacing_base),
                const OrientationSectionTitle(Strings.orientationQuotidien),
                const SizedBox(height: Margins.spacing_s),
                Text(
                  accroche,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
                ),
              ],
              const SizedBox(height: Margins.spacing_base),
              ExternalLinkSemantics(
                label: Strings.orientationVoirDetail,
                destination: LinkDestination.inApp,
                onTap: onDetail,
                child: DsfrLink(
                  label: Strings.orientationVoirDetail,
                  icon: DsfrIcons.systemArrowRightLine,
                  iconPosition: DsfrLinkIconPosition.end,
                  onTap: onDetail,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        borderRadius: borderRadius,
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: isCompact ? content : SingleChildScrollView(child: content),
      ),
    );
  }
}

// L'API ne fournit ni photo ni vidéo : une illustration générique sur toutes les cartes.
class OrientationMetierIllustration extends StatelessWidget {
  const OrientationMetierIllustration({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: DsfrColorDecisions.isLightMode(context) ? AppColors.accent3Lighten : DsfrColors.greenMenthe125,
          child: Center(
            child: Icon(
              DsfrIcons.mapCompass3Line,
              size: 48,
              color: DsfrColorDecisions.artworkMajorBlueFrance(context),
            ),
          ),
        ),
      ),
    );
  }
}

class OrientationMetierTitle extends StatelessWidget {
  const OrientationMetierTitle({super.key, required this.libelle, required this.autoFocus});

  final String libelle;
  final bool autoFocus;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      headingLevel: 2,
      child: Text(libelle, style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleBlueFrance(context))),
    );
    return autoFocus ? AutoFocusA11y(child: title) : title;
  }
}

class OrientationSectionTitle extends StatelessWidget {
  const OrientationSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      headingLevel: 3,
      child: Text(title, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
    );
  }
}

class OrientationRaisons extends StatelessWidget {
  const OrientationRaisons({super.key, required this.raisons});

  final List<String> raisons;

  @override
  Widget build(BuildContext context) {
    if (raisons.isEmpty) return const SizedBox.shrink();
    return MergeSemantics(
      child: Semantics(
        label: Strings.orientationRaisonsA11y(raisons),
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(DsfrIcons.healthHeartFill, size: 16, color: DsfrColorDecisions.textMentionGrey(context)),
            const SizedBox(width: Margins.spacing_xs),
            Expanded(
              child: Text(
                raisons.join(", "),
                style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OrientationContextesChips extends StatelessWidget {
  const OrientationContextesChips({super.key, required this.contextes});

  final List<String> contextes;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: DsfrSpacings.s1w,
      runSpacing: DsfrSpacings.s1v,
      children: [
        for (final contexte in contextes)
          DsfrTag(
            label: contexte,
            size: DsfrComponentSize.sm,
            backgroundColor: DsfrColorDecisions.backgroundContrastGrey(context),
            textColor: DsfrColorDecisions.textLabelGrey(context),
          ),
      ],
    );
  }
}

bool isOrientationLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) >= 1.3;

// Texte agrandi ou écran peu haut (paysage) : la page défile avec la carte à sa hauteur naturelle, sans pile ni geste,
// et les boutons suivent la carte au lieu d'être fixés en bas.
bool isOrientationCompactLayout(BuildContext context) =>
    isOrientationLargeText(context) || MediaQuery.sizeOf(context).height < 480;

class OrientationDecisionBar extends StatelessWidget {
  const OrientationDecisionBar({super.key, required this.onDecision});

  final void Function(DecisionProposition decision) onDecision;

  @override
  Widget build(BuildContext context) {
    final jePasse = DsfrButton(
      label: Strings.orientationJePasse,
      icon: DsfrIcons.systemCloseLine,
      variant: DsfrButtonVariant.secondary,
      size: DsfrComponentSize.lg,
      onPressed: () => onDecision(DecisionProposition.passe),
    );
    final jaime = DsfrButton(
      label: Strings.orientationJaime,
      icon: DsfrIcons.healthHeartFill,
      variant: DsfrButtonVariant.primary,
      size: DsfrComponentSize.lg,
      onPressed: () => onDecision(DecisionProposition.aime),
    );
    if (isOrientationLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          jePasse,
          const SizedBox(height: Margins.spacing_s),
          jaime,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: jePasse),
        const SizedBox(width: Margins.spacing_base),
        Expanded(child: jaime),
      ],
    );
  }
}

class OrientationBottomBar extends StatelessWidget {
  const OrientationBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        border: Border(top: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: const EdgeInsets.all(Margins.spacing_base), child: child),
      ),
    );
  }
}
