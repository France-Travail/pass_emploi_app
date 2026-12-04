import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_textes.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_bottom_sheet.dart';

enum PocAidesReponseRetour { oui, pasEncore }

/// « Tu as pu faire la simulation ? », quand le jeune referme le simulateur ouvert depuis son plan. Rien n'est
/// enregistré sans sa réponse : « Oui, c'est fait » suit la même règle qu'une coche (fenêtre de déclaration pour une
/// démarche France Travail ou une action Mission Locale) ; « Pas encore » ne fait rien.
class PocAidesFenetreRetour extends StatelessWidget {
  const PocAidesFenetreRetour({super.key, required this.action});

  final ActionPlanAction action;

  /// null = fenêtre refermée sans réponse.
  static Future<PocAidesReponseRetour?> show(BuildContext context, ActionPlanAction action) {
    return showDsfrBottomSheet<PocAidesReponseRetour>(
      context: context,
      name: 'poc/aides-jeunes/tu-as-pu-faire-la-simulation',
      builder: (context) => PocAidesFenetreRetour(action: action),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = action.serviceName;
    return DsfrBottomSheet(
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsfrButton(
            label: PocAidesTextes.retourOui,
            icon: DsfrIcons.systemCheckLine,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(PocAidesReponseRetour.oui),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          DsfrButton(
            label: PocAidesTextes.retourPasEncore,
            variant: DsfrButtonVariant.secondary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(PocAidesReponseRetour.pasEncore),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A11y 7.1 / 10.2 : le titre est un en-tête et reçoit le focus du lecteur d'écran à l'ouverture.
          AutoFocusA11y(
            child: Semantics(
              headingLevel: 1,
              child: Text(
                PocAidesTextes.retourTitre,
                style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
            ),
          ),
          const SizedBox(height: DsfrSpacings.s3v),
          DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.backgroundAltGrey(context),
              borderRadius: BorderRadius.circular(DsfrSpacings.s1v),
            ),
            child: Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s3v),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(action.label, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
                  if (service != null)
                    Text(service, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
