import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/pages/accueil/changement_profil_page.dart';
import 'package:pass_emploi_app/presentation/accueil/changement_profil_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class AccueilChangementProfil extends StatelessWidget {
  const AccueilChangementProfil({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, ChangementProfilViewModel?>(
      distinct: true,
      converter: ChangementProfilViewModel.bandeau,
      builder: (context, viewModel) {
        if (viewModel == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s3v, DsfrSpacings.s2w, 0),
          child: _Bandeau(viewModel),
        );
      },
    );
  }
}

class _Bandeau extends StatelessWidget {
  const _Bandeau(this.viewModel);

  final ChangementProfilViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final color = DsfrColorDecisions.textDefaultInfo(context);
    final style = DsfrTextStyle.bodySm(color: color).copyWith(height: 24 / 14);
    return Material(
      color: DsfrColorDecisions.backgroundContrastInfo(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsfrSpacings.s1w,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: DsfrSpacings.s2w, bottom: DsfrSpacings.s1v),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: DsfrSpacings.s1w,
                            children: [
                              ExcludeSemantics(child: Icon(DsfrIcons.systemFrInfoFill, color: color, size: 24)),
                              Expanded(
                                child: Text(
                                  viewModel.titreBandeau,
                                  style: style.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            viewModel.descriptionBandeau,
                            style: style,
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      link: true,
                      child: InkWell(
                        onTap: () {
                          viewModel.fermerBandeau();
                          Navigator.of(context).push(ChangementProfilPage.route());
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: Text(
                              Strings.changementProfilDetails,
                              style: style.copyWith(decoration: TextDecoration.underline, decorationColor: color),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: DsfrSpacings.s1v),
              child: IconButton(
                icon: Icon(
                  DsfrIcons.systemCloseLine,
                  color: color,
                  size: 16,
                  semanticLabel: Strings.changementProfilFermer,
                ),
                onPressed: viewModel.fermerBandeau,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
