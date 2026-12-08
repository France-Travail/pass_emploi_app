import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/changement_profil/changement_profil_actions.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';
import 'package:pass_emploi_app/pages/changement_profil/changement_profil_page.dart';
import 'package:pass_emploi_app/presentation/changement_profil/changement_profil_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

/// Bandeau d'accueil annonçant un changement de profil, jusqu'à ce que le
/// jeune le ferme ou en consulte le détail.
class AccueilChangementProfil extends StatelessWidget {
  final ChangementProfil changement;

  const AccueilChangementProfil(this.changement);

  @override
  Widget build(BuildContext context) {
    final textes = ChangementProfilTextes.de(changement);
    return DsfrAlert(
      type: DsfrAlertType.info,
      title: textes.titreBandeau,
      description: DsfrAlertDescriptionWidget(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              textes.descriptionBandeau,
              style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
            ),
            const SizedBox(height: DsfrSpacings.s1w),
            DsfrLink(
              label: ChangementProfilTextes.lienCeQuiChange,
              onTap: () => Navigator.of(context).push(ChangementProfilPage.materialPageRoute(changement)),
            ),
          ],
        ),
      ),
      onClose: () => StoreProvider.of<AppState>(context, listen: false).dispatch(ChangementProfilVuAction()),
    );
  }
}
