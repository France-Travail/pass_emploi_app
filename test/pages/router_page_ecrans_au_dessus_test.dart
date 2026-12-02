import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/pages/router_page.dart';
import 'package:pass_emploi_app/presentation/router_page_view_model.dart';

void main() {
  group("écrans poussés au-dessus du routeur", () {
    test("sont retirés une fois connecté, même quand le questionnaire remplace l'accueil (mode démo)", () {
      expect(
        shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.login, RouterPageDisplayState.onboardingQuestionnaire),
        isTrue,
      );
      expect(shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.login, RouterPageDisplayState.splash), isTrue);
      expect(shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.login, RouterPageDisplayState.cgu), isTrue);
      expect(shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.login, RouterPageDisplayState.main), isTrue);
    });

    test("restent tant qu'on reste sur la page de connexion ou dans le questionnaire", () {
      expect(shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.login, RouterPageDisplayState.login), isTrue);
      expect(
        shouldRemoveScreensAboveRouterPage(
          RouterPageDisplayState.onboardingQuestionnaire,
          RouterPageDisplayState.onboardingQuestionnaire,
        ),
        isFalse,
      );
      expect(
        shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.splash, RouterPageDisplayState.onboardingQuestionnaire),
        isFalse,
      );
    });

    test("sont retirés en quittant l'accueil, comme avant", () {
      expect(shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.main, RouterPageDisplayState.cgu), isTrue);
      expect(shouldRemoveScreensAboveRouterPage(RouterPageDisplayState.main, RouterPageDisplayState.main), isTrue);
    });
  });
}
