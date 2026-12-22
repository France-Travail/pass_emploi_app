import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/presentation/accueil/accueil_item.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/launcher_utils.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_pictogram.dart';

const _pictoColumnWidth = 82.0;
const _pictoSize = 56.0;
const _iconSize = 16.0;
const _closeTapTargetSize = 48.0;

/// Maquette : Figma Jeune_MVP, « Accueil/Sondage – campagne évaluation (tuile) ».
class RemoteCampagneAccueilCard extends StatelessWidget {
  const RemoteCampagneAccueilCard(this.item);
  final RemoteCampagneAccueilItem item;

  void _onTap() {
    PassEmploiMatomoTracker.instance.trackOutlink(item.url);
    launchExternalUrl(item.url);
  }

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(4));
    // A11y 5.1 : la tuile entière est un lien ; le bouton de fermeture reste un élément distinct.
    return ExternalLinkSemantics(
      label: '${item.title}. ${item.cta}',
      onTap: _onTap,
      url: item.url,
      excludeSemantics: false,
      child: Material(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: DsfrColorDecisions.borderActionHighBlueFrance(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _onTap,
          excludeFromSemantics: true,
          child: Stack(
            children: [
              ExcludeSemantics(child: _Content(item)),
              Positioned(
                top: 0,
                right: 0,
                child: _CloseButton(
                  onPressed: item.onDismissed,
                  semanticsLabel: "${Strings.closeDialog} ${item.title}",
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content(this.item);
  final RemoteCampagneAccueilItem item;

  @override
  Widget build(BuildContext context) {
    final iconColor = DsfrColorDecisions.textActionHighBlueFrance(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _pictoColumnWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s1w, vertical: DsfrSpacings.s2w),
              child: Center(child: DsfrPictogram(asset: Drawables.pictogramCommunity, size: _pictoSize)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s1w, vertical: DsfrSpacings.s2w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    // Laisse libre la zone tactile du bouton de fermeture (48 dp moins la marge droite du contenu).
                    padding: const EdgeInsets.only(right: _closeTapTargetSize - DsfrSpacings.s1w),
                    child: Text(
                      item.title,
                      style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleBlueFrance(context)),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        // Espace insécable : l'icône ne passe jamais seule à la ligne.
                        TextSpan(text: '${item.cta} '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(DsfrIcons.systemExternalLinkLine, size: _iconSize, color: iconColor),
                        ),
                      ],
                    ),
                    style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icône de 16 dp placée comme sur la maquette (marge de 8 dp à droite, centrée sur la 1re ligne du titre),
/// dans une zone tactile de 48 × 48 dp.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed, required this.semanticsLabel});

  final VoidCallback onPressed;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: semanticsLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: _closeTapTargetSize,
          child: Padding(
            padding: const EdgeInsets.only(top: DsfrSpacings.s2w, right: DsfrSpacings.s1w),
            child: Align(
              alignment: Alignment.topRight,
              child: Icon(
                DsfrIcons.systemCloseLine,
                size: _iconSize,
                color: DsfrColorDecisions.textActionHighBlueFrance(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
