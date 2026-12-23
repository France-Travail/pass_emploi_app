import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_aucun_favori_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class OrientationAucunFavoriContent extends StatelessWidget {
  const OrientationAucunFavoriContent({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, OrientationAucunFavoriViewModel>(
      converter: OrientationAucunFavoriViewModel.create,
      distinct: true,
      builder: _content,
    );
  }

  Widget _content(BuildContext context, OrientationAucunFavoriViewModel viewModel) {
    final textStyle = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
    );
  }
}
