import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/pages/accueil/changement_profil_page.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class AccueilChangementProfil extends StatelessWidget {
  const AccueilChangementProfil({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, User?>(
      distinct: true,
      converter: (store) {
        final state = store.state;
        if (!state.showProfileChange || !state.configurationState.getBrand().isCej) return null;
        return switch (state.accompagnement()) {
          Accompagnement.ftDemandeurDEmploi || Accompagnement.ftEspaceCandidat => state.user(),
          _ => null,
        };
      },
      builder: (context, user) {
        if (user == null) return const SizedBox.shrink();
        final store = StoreProvider.of<AppState>(context);
        void dismiss() => store.dispatch(DismissProfileChangeAction(user));

        return Padding(
          padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s3v, DsfrSpacings.s2w, 0),
          child: _Bandeau(
            isDemandeur: user.accompagnement == Accompagnement.ftDemandeurDEmploi,
            onClose: dismiss,
            onDetails: () {
              if (!identical(store.state.user(), user) || !store.state.showProfileChange) return;
              dismiss();
              Navigator.of(context).push(ChangementProfilPage.route(user));
            },
          ),
        );
      },
    );
  }
}

class _Bandeau extends StatelessWidget {
  const _Bandeau({required this.isDemandeur, required this.onClose, required this.onDetails});

  final bool isDemandeur;
  final VoidCallback onClose;
  final VoidCallback onDetails;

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
                                  isDemandeur ? Strings.changementProfilInscrit : Strings.changementProfilNonInscrit,
                                  style: style.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isDemandeur
                                ? Strings.changementProfilInscritDescription
                                : Strings.changementProfilNonInscritDescription,
                            style: style,
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      link: true,
                      child: InkWell(
                        onTap: onDetails,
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
                onPressed: onClose,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
