import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_widgets.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/launcher_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/a11y_bullet_list.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

/// Détail d'un métier de la pile. La page se ferme sur la décision prise, que la pile applique à sa carte courante.
class OrientationMetierDetailPage extends StatelessWidget {
  const OrientationMetierDetailPage({super.key, required this.metier, this.withDecision = true});

  final OrientationMetierViewModel metier;
  final bool withDecision;

  static MaterialPageRoute<DecisionProposition?> route(OrientationMetierViewModel metier) {
    return MaterialPageRoute<DecisionProposition?>(builder: (_) => OrientationMetierDetailPage(metier: metier));
  }

  static MaterialPageRoute<void> consultationRoute(OrientationMetierViewModel metier) {
    return MaterialPageRoute<void>(
      builder: (_) => OrientationMetierDetailPage(metier: metier, withDecision: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = isOrientationCompactLayout(context);
    final decisionBar = withDecision
        ? OrientationDecisionBar(onDecision: (decision) => Navigator.of(context).pop(decision))
        : null;
    return Tracker(
      tracking: AnalyticsScreenNames.orientationMetierDetail,
      child: Scaffold(
        backgroundColor: DsfrColorDecisions.backgroundAltGrey(context),
        appBar: const BackAppBar(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(Margins.spacing_base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AutoFocusA11y(
                child: Semantics(
                  headingLevel: 1,
                  child: Text(
                    metier.libelle,
                    style: DsfrTextStyle.headline2(color: DsfrColorDecisions.textTitleGrey(context)),
                  ),
                ),
              ),
              const SizedBox(height: Margins.spacing_s),
              OrientationRaisons(raisons: metier.raisons),
              const SizedBox(height: Margins.spacing_base),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: const OrientationMetierIllustration(height: 160),
              ),
              if (metier.accroche != null || metier.activites.isNotEmpty)
                _Section(
                  title: Strings.orientationQuotidien,
                  children: [
                    if (metier.accroche case final accroche?) _Paragraph(accroche),
                    if (metier.activites.isNotEmpty) A11yBulletList(items: metier.activites),
                  ],
                ),
              if (metier.contextes.isNotEmpty)
                _Section(
                  title: Strings.orientationConditions,
                  children: [OrientationContextesChips(contextes: metier.contextes)],
                ),
              if (metier.lieux.isNotEmpty)
                _Section(
                  title: Strings.orientationOuTuTravailles,
                  children: [A11yBulletList(items: metier.lieux)],
                ),
              if (metier.accesEmploi case final accesEmploi?)
                _Section(title: Strings.orientationPourYAcceder, children: [_Paragraph(accesEmploi)]),
              const SizedBox(height: Margins.spacing_base),
              Text(
                Strings.orientationSource(metier.codeRome),
                style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
              ),
              const SizedBox(height: Margins.spacing_s),
              if (metier.lienMetierScope case final lienMetierScope?)
                Align(
                  alignment: Alignment.centerLeft,
                  child: ExternalLinkSemantics(
                    label: Strings.orientationVoirMetierScope,
                    url: lienMetierScope,
                    onTap: () => _openMetierScope(lienMetierScope),
                    child: DsfrLink(
                      label: Strings.orientationVoirMetierScope,
                      icon: DsfrIcons.systemExternalLinkLine,
                      iconPosition: DsfrLinkIconPosition.end,
                      onTap: () => _openMetierScope(lienMetierScope),
                    ),
                  ),
                ),
              if (isCompact && decisionBar != null) ...[const SizedBox(height: Margins.spacing_base), decisionBar],
            ],
          ),
        ),
        bottomNavigationBar: isCompact || decisionBar == null ? null : OrientationBottomBar(child: decisionBar),
      ),
    );
  }

  void _openMetierScope(String lienMetierScope) {
    OrientationTrackingEvent.metierScope(metier.codeRome).send();
    launchExternalUrl(lienMetierScope);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Margins.spacing_base),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Margins.spacing_base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrientationSectionTitle(title),
              const SizedBox(height: Margins.spacing_s),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Margins.spacing_s),
      child: Text(text, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))),
    );
  }
}
