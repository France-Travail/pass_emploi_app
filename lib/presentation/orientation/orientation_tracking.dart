import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';

enum OrientationEntryPoint {
  accueil(AnalyticsEventNames.orientationEntryPointAccueil),
  accueilPlanAction(AnalyticsEventNames.orientationEntryPointAccueilPlanAction);

  const OrientationEntryPoint(this.trackingLabel);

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
