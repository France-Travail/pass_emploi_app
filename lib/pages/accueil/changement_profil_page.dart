import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/scroll_to_top_on_a11y_focus.dart';
import 'package:pass_emploi_app/widgets/close_on_profile_change.dart';

class ChangementProfilPage extends StatelessWidget {
  const ChangementProfilPage._(this.user);

  final User user;

  static MaterialPageRoute<void> route(User user) => MaterialPageRoute(builder: (_) => ChangementProfilPage._(user));

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: AnalyticsScreenNames.changementProfil,
      child: CloseOnProfileChange(
        owner: user,
        child: Scaffold(
          backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
          body: SafeArea(
            child: Column(
              children: [
                const _Header(),
                Expanded(child: _Situation(user)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(DsfrSpacings.s1v, DsfrSpacings.s1v, DsfrSpacings.s2w, DsfrSpacings.s1v),
      child: Row(
        spacing: DsfrSpacings.s1v,
        children: [
          ScrollToTopOnA11yFocus(
            child: IconButton(
              icon: Icon(DsfrIcons.systemArrowLeftSLine, semanticLabel: Strings.back),
              color: DsfrColorDecisions.textActionHighBlueFrance(context),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: AutoFocusA11y(
              child: Semantics(
                headingLevel: 1,
                onDidGainAccessibilityFocus: () => scrollScreenToTopForA11y(context),
                child: Text(
                  Strings.changementProfilTitre,
                  style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Situation extends StatelessWidget {
  const _Situation(this.user);

  final User user;

  @override
  Widget build(BuildContext context) {
    final isDemandeur = user.accompagnement == Accompagnement.ftDemandeurDEmploi;
    final color = DsfrColorDecisions.textTitleGrey(context);
    final style = DsfrTextStyle.bodyMd(color: color).copyWith(height: 1.5);
    final changes = isDemandeur ? Strings.changementProfilDemandeurListe : Strings.changementProfilCandidatListe;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s1w, DsfrSpacings.s2w, DsfrSpacings.s3w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsfrSpacings.s2w,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                color: DsfrColorDecisions.backgroundContrastGrey(context),
                borderRadius: BorderRadius.circular(DsfrSpacings.s3v),
              ),
              padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s1w, vertical: 2),
              child: Text(
                isDemandeur ? Strings.changementProfilDemandeur : Strings.changementProfilCandidat,
                style: DsfrTextStyle.bodyXs(color: color).copyWith(height: 20 / 12),
              ),
            ),
          ),
          Text(
            isDemandeur ? Strings.changementProfilDemandeurDescription : Strings.changementProfilCandidatDescription,
            style: style,
          ),
          Semantics(
            container: true,
            headingLevel: 2,
            child: Text(
              Strings.changementProfilDetails,
              style: DsfrTextStyle.headline5(color: color).copyWith(height: 1.3),
            ),
          ),
          Semantics(
            container: true,
            explicitChildNodes: true,
            role: SemanticsRole.list,
            child: Column(
              spacing: DsfrSpacings.s2w,
              children: [
                for (final change in changes)
                  Semantics(
                    container: true,
                    role: SemanticsRole.listItem,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsfrSpacings.s1w,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            '•',
                            style: DsfrTextStyle.bodyMdBold(
                              color: DsfrColorDecisions.textActionHighBlueFrance(context),
                            ),
                          ),
                        ),
                        Expanded(child: Text(change, style: style)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (isDemandeur)
            DsfrButton(
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.lg,
              label: Strings.actionPlanDeclarationVoirAgenda,
              onPressed: () {
                final store = StoreProvider.of<AppState>(context);
                if (!identical(store.state.user(), user)) return;
                Navigator.pop(context);
                store.dispatch(HandleDeepLinkAction(MonSuiviDeepLink(), DeepLinkOrigin.inAppNavigation));
              },
            ),
        ],
      ),
    );
  }
}
