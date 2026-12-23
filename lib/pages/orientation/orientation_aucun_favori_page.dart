import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_aucun_favori_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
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
      child: StoreConnector<AppState, OrientationAucunFavoriViewModel>(
        converter: OrientationAucunFavoriViewModel.create,
        distinct: true,
        builder: (context, viewModel) => _scaffold(context, viewModel),
      ),
    );
  }

  Widget _scaffold(BuildContext context, OrientationAucunFavoriViewModel viewModel) {
    final textStyle = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    return Scaffold(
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
              Center(
                child: Image.asset(Drawables.illustrationRechercheEmpty, width: 212, excludeFromSemantics: true),
              ),
              const SizedBox(height: Margins.spacing_m),
              Semantics(
                headingLevel: 2,
                child: Text(
                  Strings.orientationAucunFavoriMessage,
                  textAlign: TextAlign.center,
                  style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                ),
              ),
              const SizedBox(height: Margins.spacing_base),
              Text(Strings.orientationAucunFavoriExplication, textAlign: TextAlign.center, style: textStyle),
              if (viewModel.withConseiller) ...[
                const SizedBox(height: Margins.spacing_base),
                Text(Strings.orientationAucunFavoriConseiller, textAlign: TextAlign.center, style: textStyle),
              ],
              const SizedBox(height: Margins.spacing_m),
              DsfrButton(
                label: Strings.orientationAucunFavoriRevoirCentresInteret,
                variant: DsfrButtonVariant.primary,
                size: DsfrComponentSize.lg,
                onPressed: () => Navigator.of(context).push(OrientationQuestionsPage.route()),
              ),
              if (viewModel.withConseiller) ...[
                const SizedBox(height: Margins.spacing_s),
                DsfrButton(
                  label: Strings.orientationAucunFavoriEnParler,
                  variant: DsfrButtonVariant.secondary,
                  size: DsfrComponentSize.lg,
                  onPressed: viewModel.parlerAuConseiller,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
