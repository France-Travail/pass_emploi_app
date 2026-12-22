import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';

enum OrientationEntryPoint {
  accueil(AnalyticsEventNames.orientationEntryPointAccueil),
  accueilPlanAction(AnalyticsEventNames.orientationEntryPointAccueilPlanAction);

  const OrientationEntryPoint(this.trackingLabel);

  final String trackingLabel;
}

enum OrientationDecisionSource {
  geste(AnalyticsEventNames.orientationDecisionGeste),
  bouton(AnalyticsEventNames.orientationDecisionBouton),
  detail(AnalyticsEventNames.orientationDecisionDetail);

  const OrientationDecisionSource(this.trackingLabel);

  final String trackingLabel;
}

/// Évènements Matomo de l'orientation. Ils ne portent jamais de donnée personnelle : seulement des libellés fixes, des
/// codes du référentiel ROME et des positions dans le parcours.
class OrientationTrackingEvent extends Equatable {
  final String action;
  final String? name;
  final int? value;

  const OrientationTrackingEvent(this.action, {this.name, this.value});

  OrientationTrackingEvent.tuile(OrientationEntryPoint entryPoint)
    : this(AnalyticsEventNames.orientationEntryTileAction, name: entryPoint.trackingLabel);

  const OrientationTrackingEvent.voirLesMetiers({required int choicesCount})
    : this(AnalyticsEventNames.orientationVoirLesMetiersAction, value: choicesCount);

  const OrientationTrackingEvent.carteAffichee(int numero)
    : this(AnalyticsEventNames.orientationCarteAfficheeAction, value: numero);

  const OrientationTrackingEvent.detail(int numero) : this(AnalyticsEventNames.orientationDetailAction, value: numero);

  OrientationTrackingEvent.decision(DecisionProposition decision, OrientationDecisionSource source, int numero)
    : this(
        decision == DecisionProposition.aime
            ? AnalyticsEventNames.orientationJaimeAction
            : AnalyticsEventNames.orientationJePasseAction,
        name: source.trackingLabel,
        value: numero,
      );

  const OrientationTrackingEvent.metierScope(String codeRome)
    : this(AnalyticsEventNames.orientationMetierScopeAction, name: codeRome);

  const OrientationTrackingEvent.abandon(int numero)
    : this(AnalyticsEventNames.orientationAbandonAction, value: numero);

  void send() {
    PassEmploiMatomoTracker.instance.trackEvent(
      eventCategory: AnalyticsEventNames.orientationCategory,
      action: action,
      eventName: name,
      eventValue: value,
    );
  }

  @override
  List<Object?> get props => [action, name, value];
}
