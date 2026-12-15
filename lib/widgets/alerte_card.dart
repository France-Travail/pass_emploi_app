import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/models/alerte/alerte.dart';
import 'package:pass_emploi_app/models/alerte/immersion_alerte.dart';
import 'package:pass_emploi_app/models/alerte/offre_emploi_alerte.dart';
import 'package:pass_emploi_app/models/alerte/service_civique_alerte.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_emploi_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_immersion_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_service_civique_page.dart';
import 'package:pass_emploi_app/presentation/alerte/alerte_navigation_state.dart';
import 'package:pass_emploi_app/presentation/alerte_card_view_model.dart';
import 'package:pass_emploi_app/presentation/alerte_navigator_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/redux/store_connector_aware.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';

class AlerteNavigator extends StatefulWidget {
  final Widget child;

  AlerteNavigator({required this.child});

  @override
  State<AlerteNavigator> createState() => _AlerteNavigatorState();
}

class _AlerteNavigatorState extends State<AlerteNavigator> {
  bool _shouldNavigate = true;

  @override
  Widget build(BuildContext context) {
    return StoreConnectorAware<AlerteNavigatorViewModel>(
      converter: (store) => AlerteNavigatorViewModel.create(store),
      builder: (_, _) => widget.child,
      onWillChange: _onWillChange,
      distinct: true,
    );
  }

  void _onWillChange(AlerteNavigatorViewModel? _, AlerteNavigatorViewModel? newViewModel) {
    if (!_shouldNavigate || newViewModel == null) return;
    final Widget? page = switch (newViewModel.searchNavigationState) {
      AlerteNavigationState.OFFRE_EMPLOI => RechercheOffreEmploiPage(onlyAlternance: false),
      AlerteNavigationState.OFFRE_ALTERNANCE => RechercheOffreEmploiPage(onlyAlternance: true),
      AlerteNavigationState.OFFRE_IMMERSION => RechercheOffreImmersionPage(),
      AlerteNavigationState.SERVICE_CIVIQUE => RechercheOffreServiceCiviquePage(),
      AlerteNavigationState.NONE => null,
    };
    if (page != null) {
      _shouldNavigate = false;
      Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) => _shouldNavigate = true);
    }
  }
}

class AlerteCardContent extends StatelessWidget {
  const AlerteCardContent({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onDelete,
    required this.onTap,
    required this.trackingSource,
    this.headingLevel,
  });

  final String title;
  final String subtitle;
  final void Function()? onDelete;
  final void Function() onTap;
  final AlerteCardTrackingSource trackingSource;

  /// A11y 7.1 : niveau de titre de la carte (son nœud bouton, type et intitulé réunis), selon la page ; aucun si null.
  final int? headingLevel;

  @override
  Widget build(BuildContext context) {
    void onCardTap() {
      _trackAlerteCardPressed(trackingSource);
      onTap();
    }

    final cardLabel = '$title, $subtitle';
    return Material(
      color: DsfrColorDecisions.backgroundDefaultGrey(context),
      borderRadius: const BorderRadius.all(Radius.circular(4)),
      child: InkWell(
        onTap: onCardTap,
        // A11y : l'action est portée par le nœud bouton ci-dessous, distinct du bouton de suppression.
        excludeFromSemantics: true,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        // A11y 8.5 : contour de focus DSFR (#0A76F6) à la place du voile gris de Material (1,3:1).
        focusColor: DsfrColorDecisions.backgroundTransparent(context),
        child: Builder(
          // Focus de l'InkWell lui-même : la carte ne s'entoure pas quand c'est sa corbeille qui a le focus.
          builder: (context) => DsfrFocusWidget(
            isFocused: Focus.of(context).hasPrimaryFocus,
            borderRadius: const BorderRadius.all(Radius.circular(4)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(4)),
                border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(DsfrSpacings.s3v),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        container: true,
                        button: true,
                        headingLevel: headingLevel,
                        label: cardLabel,
                        onTap: onCardTap,
                        excludeSemantics: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                            ),
                            Text(
                              subtitle,
                              style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textTitleGrey(context)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (onDelete != null)
                      _ButtonFocusRing(
                        child: IconButton(
                          onPressed: onDelete,
                          // A11y 5.1 (contre-visite Access42 du 06/11/2026) : chaque bouton nomme son alerte. Le type
                          // seul ne suffit pas : deux alertes peuvent s'appeler « Emploi ».
                          tooltip: Strings.alerteDeleteA11y(cardLabel),
                          focusColor: DsfrColorDecisions.backgroundTransparent(context),
                          icon: Icon(
                            DsfrIcons.systemDeleteBinLine,
                            color: DsfrColorDecisions.textTitleBlueFrance(context),
                            size: DsfrSpacings.s2w,
                          ),
                        ),
                      ),
                    Icon(
                      DsfrIcons.systemArrowRightSLine,
                      color: DsfrColorDecisions.textTitleBlueFrance(context),
                      size: DsfrSpacings.s2w,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A11y 8.5 : contour de focus DSFR autour d'un bouton rond ; le [Focus] englobant signale celui du bouton.
class _ButtonFocusRing extends StatelessWidget {
  const _ButtonFocusRing({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      child: Builder(
        builder: (context) => DsfrFocusWidget(
          isFocused: Focus.of(context).hasFocus,
          borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s3w)),
          child: child,
        ),
      ),
    );
  }
}

enum AlerteCardTrackingSource { accueil, alertes }

void _trackAlerteCardPressed(AlerteCardTrackingSource source) {
  PassEmploiMatomoTracker.instance.trackEvent(
    eventCategory: AnalyticsEventNames.alerteCategory,
    action: AnalyticsEventNames.alerteCardPressed,
    eventName: source.name,
  );
}

class AlerteCard extends StatelessWidget {
  final Alerte alerte;

  AlerteCard(this.alerte);

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, AlerteCardViewModel>(
      converter: (store) => AlerteCardViewModel.create(store),
      builder: (context_, viewModel) => _Body(alerte, viewModel),
      distinct: true,
    );
  }
}

class _Body extends StatelessWidget {
  final Alerte alerte;
  final AlerteCardViewModel viewModel;

  _Body(this.alerte, this.viewModel);

  @override
  Widget build(BuildContext context) {
    final alerteCast = alerte;
    return switch (alerteCast) {
      OffreEmploiAlerte() => _buildEmploiAndAlternanceCard(alerteCast, viewModel),
      ImmersionAlerte() => _buildImmersionCard(alerteCast, viewModel),
      ServiceCiviqueAlerte() => _buildServiceCiviqueCard(alerteCast, viewModel),
      _ => Container(),
    };
  }
}

Widget _buildEmploiAndAlternanceCard(OffreEmploiAlerte alerte, AlerteCardViewModel viewModel) {
  return AlerteCardContent(
    title: _buildAlerteTitle(alerte.onlyAlternance ? Strings.alternanceTag : Strings.emploiTag),
    subtitle: _buildAlerteSubtitle(alerte.title),
    onTap: () => viewModel.fetchAlerteResult(alerte),
    onDelete: null,
    trackingSource: AlerteCardTrackingSource.accueil,
  );
}

Widget _buildImmersionCard(ImmersionAlerte alerte, AlerteCardViewModel viewModel) {
  return AlerteCardContent(
    title: _buildAlerteTitle(Strings.immersionTag),
    subtitle: _buildAlerteSubtitle(alerte.title),
    onTap: () => viewModel.fetchAlerteResult(alerte),
    onDelete: null,
    trackingSource: AlerteCardTrackingSource.accueil,
  );
}

Widget _buildServiceCiviqueCard(ServiceCiviqueAlerte alerte, AlerteCardViewModel viewModel) {
  return AlerteCardContent(
    title: _buildAlerteTitle(Strings.serviceCiviqueTag),
    subtitle: _buildAlerteSubtitle(alerte.titre),
    onTap: () => viewModel.fetchAlerteResult(alerte),
    onDelete: null,
    trackingSource: AlerteCardTrackingSource.accueil,
  );
}

String _buildAlerteTitle(String tagLabel) => tagLabel;

String _buildAlerteSubtitle(String title) {
  return title;
}
