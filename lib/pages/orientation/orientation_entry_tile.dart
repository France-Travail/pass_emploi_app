import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/ui/app_colors.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';

enum OrientationEntryPoint {
  accueil(AnalyticsEventNames.orientationEntryPointAccueil),
  accueilPlanAction(AnalyticsEventNames.orientationEntryPointAccueilPlanAction);

  const OrientationEntryPoint(this.trackingName);

  final String trackingName;
}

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
                  child: Row(
                    children: [
                      const _CompassPastille(),
                      const SizedBox(width: Margins.spacing_base),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DsfrBadge(
                              label: Strings.newPillule,
                              type: DsfrBadgeType.news,
                              size: DsfrComponentSize.sm,
                              withIcon: true,
                            ),
                            const SizedBox(height: Margins.spacing_s),
                            Text(
                              Strings.orientationEntryTileTitle,
                              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                            ),
                            Text(
                              Strings.orientationEntryTileSubtitle,
                              style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textTitleGrey(context)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Margins.spacing_s),
                      Icon(
                        DsfrIcons.systemArrowRightSLine,
                        color: DsfrColorDecisions.textTitleBlueFrance(context),
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onTap(BuildContext context) {
    PassEmploiMatomoTracker.instance.trackEvent(
      eventCategory: AnalyticsEventNames.orientationCategory,
      action: AnalyticsEventNames.orientationEntryTileAction,
      eventName: entryPoint.trackingName,
    );
    Navigator.of(context).push(OrientationQuestionsPage.route());
  }
}

Color _backgroundColor(BuildContext context) {
  return DsfrColorDecisions.isLightMode(context) ? AppColors.accent3Lighten : DsfrColors.greenMenthe125;
}

class _CompassPastille extends StatelessWidget {
  const _CompassPastille();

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
