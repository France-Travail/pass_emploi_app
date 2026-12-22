import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';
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

  group("exploration", () {
    test("une décision porte son moyen (geste, bouton, détail) et le numéro de la carte", () {
      expect(
        OrientationTrackingEvent.decision(DecisionProposition.aime, OrientationDecisionSource.geste, 3),
        OrientationTrackingEvent(AnalyticsEventNames.orientationJaimeAction, name: "Geste", value: 3),
      );
      expect(
        OrientationTrackingEvent.decision(DecisionProposition.passe, OrientationDecisionSource.detail, 1),
        OrientationTrackingEvent(AnalyticsEventNames.orientationJePasseAction, name: "Détail", value: 1),
      );
    });

    test("l'abandon porte le numéro de la carte affichée", () {
      expect(
        OrientationTrackingEvent.abandon(4),
        OrientationTrackingEvent(AnalyticsEventNames.orientationAbandonAction, value: 4),
      );
    });

    test("le lien MétierScope porte le code ROME, jamais une donnée personnelle", () {
      expect(
        OrientationTrackingEvent.metierScope("D1102"),
        OrientationTrackingEvent(AnalyticsEventNames.orientationMetierScopeAction, name: "D1102"),
      );
    });
  });
}
