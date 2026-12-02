import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/poc_compteur_heures/compteur_anneaux.dart';
import 'package:pass_emploi_app/presentation/comptage_des_heures_card_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

class ComptageDesHeuresCard extends StatelessWidget {
  const ComptageDesHeuresCard({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, ComptageDesHeuresCardViewModel>(
      converter: (store) => ComptageDesHeuresCardViewModel.create(store),
      distinct: true,
      builder: (context, viewModel) {
        // POC (maquette « 01b - Agenda · Compteur compact – Anneaux ») : carte compacte, confettis gardés dans la carte.
        return ClipRRect(
          borderRadius: BorderRadius.circular(DsfrSpacings.s1w),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.backgroundDefaultGrey(context),
              borderRadius: BorderRadius.circular(DsfrSpacings.s1w),
              border: Border.all(color: DsfrColorDecisions.borderActionHighBlueFrance(context)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: switch (viewModel.displayState) {
                DisplayState.CONTENT => PocCompteurAnneaux(
                  heuresRealisees: viewModel.nbHeuresDeclarees,
                  heuresValidees: viewModel.nbHeuresValidees,
                  mention: viewModel.mention,
                  heuresEnCoursDeCalcul: viewModel.heuresEnCoursDeCalculCourt,
                  modeDemo: viewModel.modeDemo,
                ),
                DisplayState.LOADING => const Center(child: CircularProgressIndicator()),
                DisplayState.FAILURE => Column(
                  children: [
                    Text(
                      Strings.comptageDesHeuresError,
                      // A11y 1.1 : l'emoji est décoratif.
                      semanticsLabel: Strings.comptageDesHeuresError.removeEmojisForScreenReaders(),
                      style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: DsfrSpacings.s1w),
                    DsfrButton(
                      label: Strings.retry,
                      icon: DsfrIcons.systemRefreshLine,
                      variant: DsfrButtonVariant.secondary,
                      size: DsfrComponentSize.sm,
                      onPressed: viewModel.retry,
                    ),
                  ],
                ),
                DisplayState.EMPTY => const SizedBox.shrink(),
              },
            ),
          ),
        );
      },
    );
  }
}
