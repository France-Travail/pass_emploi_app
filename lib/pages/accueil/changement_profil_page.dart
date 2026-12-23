import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/presentation/accueil/changement_profil_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/context_extensions.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/scroll_to_top_on_a11y_focus.dart';

class ChangementProfilPage extends StatelessWidget {
  const ChangementProfilPage._();

  static MaterialPageRoute<void> route() => MaterialPageRoute(builder: (_) => const ChangementProfilPage._());

  @override
  Widget build(BuildContext context) {
    void closeIfEmpty(ChangementProfilViewModel? viewModel) {
      if (viewModel == null) context.removeOwnRoute();
    }

    return Tracker(
      tracking: AnalyticsScreenNames.changementProfil,
      child: StoreConnector<AppState, ChangementProfilViewModel?>(
        converter: ChangementProfilViewModel.details,
        distinct: true,
        onInitialBuild: closeIfEmpty,
        onDidChange: (_, viewModel) => closeIfEmpty(viewModel),
        builder: (context, viewModel) {
          if (viewModel == null) return const SizedBox.shrink();
          return Scaffold(
            backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
            body: SafeArea(
              child: Column(
                children: [
                  const _Header(),
                  Expanded(child: _Situation(viewModel)),
                ],
              ),
            ),
          );
        },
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
  const _Situation(this.viewModel);

  final ChangementProfilViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final color = DsfrColorDecisions.textTitleGrey(context);
    final style = DsfrTextStyle.bodyMd(color: color).copyWith(height: 1.5);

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
                viewModel.situation,
                style: DsfrTextStyle.bodyXs(color: color).copyWith(height: 20 / 12),
              ),
            ),
          ),
          Text(
            viewModel.description,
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
                for (final change in viewModel.changements)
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
          if (viewModel.voirAgenda case final voirAgenda?)
            DsfrButton(
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.lg,
              label: Strings.actionPlanDeclarationVoirAgenda,
              onPressed: () {
                Navigator.pop(context);
                voirAgenda();
              },
            ),
        ],
      ),
    );
  }
}
