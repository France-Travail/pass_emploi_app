import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';

void main() {
  test('le clic sur la tuile porte le point d’entrée de l’accueil classique', () {
    expect(
      OrientationTrackingEvent.tuile(OrientationEntryPoint.accueil),
      OrientationTrackingEvent(AnalyticsEventNames.orientationEntryTileAction, name: "Accueil"),
    );
  });

  test('le clic sur la tuile porte le point d’entrée de l’accueil plan d’action', () {
    expect(
      OrientationTrackingEvent.tuile(OrientationEntryPoint.accueilPlanAction),
      OrientationTrackingEvent(AnalyticsEventNames.orientationEntryTileAction, name: "Accueil plan d'action"),
    );
  });

  test('« Voir les métiers » porte le nombre de choix, sans les choix eux-mêmes', () {
    expect(
      OrientationTrackingEvent.voirLesMetiers(choicesCount: 4),
      OrientationTrackingEvent(AnalyticsEventNames.orientationVoirLesMetiersAction, value: 4),
    );
  });
}
