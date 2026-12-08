import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/changement_profil/changement_profil_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/presentation/changement_profil/changement_profil_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

class ChangementProfilPage extends StatefulWidget {
  final ChangementProfil changement;

  const ChangementProfilPage(this.changement);

  static MaterialPageRoute<void> materialPageRoute(ChangementProfil changement) {
    return MaterialPageRoute(builder: (context) => ChangementProfilPage(changement));
  }

  @override
  State<ChangementProfilPage> createState() => _ChangementProfilPageState();
}

class _ChangementProfilPageState extends State<ChangementProfilPage> {
  @override
  void initState() {
    super.initState();
    // Consulter le détail vaut lecture : le bandeau ne revient pas.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) StoreProvider.of<AppState>(context, listen: false).dispatch(ChangementProfilVuAction());
    });
  }

  @override
  Widget build(BuildContext context) {
    final textes = ChangementProfilTextes.de(widget.changement);
    final textStyle = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    return Scaffold(
      appBar: SecondaryAppBar(title: ChangementProfilTextes.titrePage),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(DsfrSpacings.s2w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsfrBadge(label: textes.etiquette, type: DsfrBadgeType.information, size: DsfrComponentSize.sm),
              const SizedBox(height: DsfrSpacings.s2w),
              Text(textes.situation, style: textStyle),
              const SizedBox(height: DsfrSpacings.s3w),
              Semantics(
                headingLevel: 2,
                child: Text(
                  ChangementProfilTextes.titreChangements,
                  style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context)),
                ),
              ),
              const SizedBox(height: DsfrSpacings.s2w),
              for (final changement in textes.changements) _Puce(changement, style: textStyle),
              if (textes.afficherAgenda) ...[
                const SizedBox(height: DsfrSpacings.s3w),
                SizedBox(
                  width: double.infinity,
                  child: DsfrButton(
                    label: ChangementProfilTextes.voirMonAgenda,
                    variant: DsfrButtonVariant.primary,
                    size: DsfrComponentSize.lg,
                    onPressed: () {
                      StoreProvider.of<AppState>(
                        context,
                        listen: false,
                      ).dispatch(HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation));
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Puce extends StatelessWidget {
  final String texte;
  final TextStyle style;

  const _Puce(this.texte, {required this.style});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DsfrSpacings.s1w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Text("•  ", style: style)),
          Expanded(child: Text(texte, style: style)),
        ],
      ),
    );
  }
}
