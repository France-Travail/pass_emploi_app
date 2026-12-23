import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_favoris_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_tile.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

class OrientationResultatPage extends StatelessWidget {
  const OrientationResultatPage({super.key, required this.metiers});

  final List<OrientationMetierViewModel> metiers;

  static Route<void> route(List<OrientationMetierViewModel> metiers) {
    return MaterialPageRoute<void>(builder: (_) => OrientationResultatPage(metiers: metiers));
  }

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: AnalyticsScreenNames.orientationResultat,
      child: Scaffold(
        backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
        appBar: const BackAppBar(),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_base, vertical: Margins.spacing_s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AutoFocusA11y(
                  child: Semantics(
                    headingLevel: 1,
                    child: Text(
                      Strings.orientationResultatTitre(metiers.length),
                      style: DsfrTextStyle.headline3(color: DsfrColorDecisions.textTitleGrey(context)),
                    ),
                  ),
                ),
                const SizedBox(height: Margins.spacing_base),
                _Bandeau(Strings.orientationResultatBandeau(metiers.length)),
                const SizedBox(height: Margins.spacing_base),
                if (metiers.length > 1) ...[
                  Semantics(
                    headingLevel: 2,
                    child: Text(
                      Strings.orientationResultatQuestion,
                      style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context)),
                    ),
                  ),
                  const SizedBox(height: Margins.spacing_s),
                ],
                for (final metier in metiers) ...[
                  OrientationMetierTile(
                    metier: metier,
                    onTap: () => Navigator.of(context).push(OrientationMetierDetailPage.consultationRoute(metier)),
                  ),
                  const SizedBox(height: Margins.spacing_s),
                ],
                const SizedBox(height: Margins.spacing_s),
                DsfrButton(
                  label: Strings.orientationResultatAutresMetiers,
                  variant: DsfrButtonVariant.secondary,
                  size: DsfrComponentSize.lg,
                  onPressed: () {},
                ),
                const SizedBox(height: Margins.spacing_s),
                DsfrButton(
                  label: Strings.orientationResultatTousLesFavoris,
                  variant: DsfrButtonVariant.secondary,
                  size: DsfrComponentSize.lg,
                  onPressed: () => Navigator.of(context).push(OrientationFavorisPage.route()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bandeau extends StatelessWidget {
  const _Bandeau(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundContrastInfo(context),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Margins.spacing_base),
        child: Row(
          children: [
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: DsfrColorDecisions.backgroundDefaultGrey(context),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(Margins.spacing_s),
                  child: Icon(
                    DsfrIcons.systemCheckboxCircleLine,
                    size: 32,
                    color: DsfrColorDecisions.textActionHighBlueFrance(context),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Margins.spacing_base),
            Expanded(
              child: Text(text, style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textDefaultGrey(context))),
            ),
          ],
        ),
      ),
    );
  }
}
