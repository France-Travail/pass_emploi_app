import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_aucun_favori_content.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

class OrientationAucunFavoriPage extends StatelessWidget {
  const OrientationAucunFavoriPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const OrientationAucunFavoriPage());
  }

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: AnalyticsScreenNames.orientationAucunFavori,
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
                      Strings.orientationAucunFavoriTitre,
                      style: DsfrTextStyle.headline3(color: DsfrColorDecisions.textTitleGrey(context)),
                    ),
                  ),
                ),
                const SizedBox(height: Margins.spacing_m),
                const OrientationAucunFavoriContent(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
