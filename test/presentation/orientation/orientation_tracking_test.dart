import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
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
    test("une décision porte le code ROME, son moyen (geste, bouton, détail) et le numéro de la carte", () {
      expect(
        OrientationTrackingEvent.decision(DecisionProposition.aime, OrientationDecisionSource.geste, "D1102", 3),
        OrientationTrackingEvent(AnalyticsEventNames.orientationJaimeAction, name: "D1102 - Geste", value: 3),
      );
      expect(
        OrientationTrackingEvent.decision(DecisionProposition.passe, OrientationDecisionSource.detail, "G1602", 1),
        OrientationTrackingEvent(AnalyticsEventNames.orientationJePasseAction, name: "G1602 - Détail", value: 1),
      );
    });

    test("l'abandon porte le code ROME et le numéro de la carte affichée", () {
      expect(
        OrientationTrackingEvent.abandon("D1102", 4),
        OrientationTrackingEvent(AnalyticsEventNames.orientationAbandonAction, name: "D1102", value: 4),
      );
    });

    test("la carte affichée et le détail portent le code ROME et le numéro", () {
      expect(
        OrientationTrackingEvent.carteAffichee("D1102", 2),
        OrientationTrackingEvent(AnalyticsEventNames.orientationCarteAfficheeAction, name: "D1102", value: 2),
      );
      expect(
        OrientationTrackingEvent.detail("D1102", 2),
        OrientationTrackingEvent(AnalyticsEventNames.orientationDetailAction, name: "D1102", value: 2),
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
