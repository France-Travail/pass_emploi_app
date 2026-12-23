import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/chat/brouillon/chat_brouillon_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_aucun_favori_view_model.dart';
import 'package:pass_emploi_app/ui/strings.dart';

import '../../dsl/app_state_dsl.dart';

void main() {
  group("conseiller", () {
    for (final (description, state, expected) in [
      ("un jeune accompagné", givenState().loggedInUser(), true),
      ("un invité", givenState().loggedInUser(loginMode: LoginMode.INVITE), false),
      (
        "un demandeur d'emploi France Travail",
        givenState().loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftDemandeurDEmploi),
        false,
      ),
      (
        "un espace candidat France Travail",
        givenState().loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat),
        false,
      ),
    ]) {
      test("pour $description, le conseiller ${expected ? "est" : "n'est pas"} proposé", () {
        final viewModel = OrientationAucunFavoriViewModel.create(state.spyStore());

        expect(viewModel.withConseiller, expected);
      });
    }
  });

  group("parler au conseiller", () {
    test("enregistre le message prérempli puis ouvre la messagerie", () {
      final store = givenState().loggedInUser().spyStore();

      OrientationAucunFavoriViewModel.create(store).parlerAuConseiller();

      expect(store.dispatchedActions, hasLength(2));
      expect(
        (store.dispatchedActions.first as SaveChatBrouillonAction).message,
        Strings.orientationMessageConseillerAucunFavori,
      );
      expect(
        store.dispatchedActions.last,
        HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation),
      );
    });

    for (final brouillon in ["", "  "]) {
      test("un brouillon vide (« $brouillon ») est remplacé par le message prérempli", () {
        final store = givenState().loggedInUser().chatBrouillon(brouillon).spyStore();

        OrientationAucunFavoriViewModel.create(store).parlerAuConseiller();

        expect(store.dispatchedActions.first, isA<SaveChatBrouillonAction>());
      });
    }

    test("un brouillon existant est conservé : la messagerie s'ouvre sans le remplacer", () {
      final store = givenState().loggedInUser().chatBrouillon("Un message en cours").spyStore();

      OrientationAucunFavoriViewModel.create(store).parlerAuConseiller();

      expect(store.dispatchedActions, [
        HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation),
      ]);
    });
  });
}
