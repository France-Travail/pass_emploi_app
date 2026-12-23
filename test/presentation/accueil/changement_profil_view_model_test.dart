import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/presentation/accueil/changement_profil_view_model.dart';

import '../../dsl/app_state_dsl.dart';

void main() {
  final demandeur = givenState().loggedInUser(
    loginMode: LoginMode.POLE_EMPLOI,
    accompagnement: Accompagnement.ftDemandeurDEmploi,
  );

  test('sans changement de situation, ni bandeau ni détail', () {
    final store = demandeur.spyStore();
    expect(ChangementProfilViewModel.bandeau(store), isNull);
    expect(ChangementProfilViewModel.details(store), isNull);
  });

  test('le détail prend le relais du bandeau une fois celui-ci fermé', () {
    final avant = demandeur.copyWith(profileChangeState: ProfileChangeState.pending).spyStore();
    expect(ChangementProfilViewModel.bandeau(avant), isNotNull);
    expect(ChangementProfilViewModel.details(avant), isNull);

    final apres = demandeur.copyWith(profileChangeState: ProfileChangeState.dismissed).spyStore();
    expect(ChangementProfilViewModel.bandeau(apres), isNull);
    expect(ChangementProfilViewModel.details(apres)?.voirAgenda, isNotNull);
  });

  test('un changement restauré est ignoré en dehors des deux situations France Travail sur CEJ', () {
    for (final state in [
      givenState().loggedInMiloUser(),
      givenPassEmploiState().loggedInUser(
        loginMode: LoginMode.POLE_EMPLOI,
        accompagnement: Accompagnement.ftDemandeurDEmploi,
      ),
    ]) {
      final store = state.copyWith(profileChangeState: ProfileChangeState.pending).spyStore();
      expect(ChangementProfilViewModel.bandeau(store), isNull);
    }
  });
}
