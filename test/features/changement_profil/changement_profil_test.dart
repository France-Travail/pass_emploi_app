import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/changement_profil/changement_profil_actions.dart';
import 'package:pass_emploi_app/features/changement_profil/changement_profil_state.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/features/login/login_state.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/changement_profil.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

import '../../doubles/mocks.dart';
import '../../dsl/app_state_dsl.dart';
import '../../dsl/matchers.dart';
import '../../dsl/sut_redux.dart';

void main() {
  group('ChangementProfil', () {
    final sut = StoreSut();
    late MockChangementProfilRepository repository;

    setUp(() {
      repository = MockChangementProfilRepository();
      when(() => repository.save(any())).thenAnswer((_) async {});
    });

    setUpAll(() => registerFallbackValue(ChangementProfil.devenuDemandeurEmploi));

    group('quand le profil passe d’espace candidat à demandeur d’emploi (cas 1)', () {
      sut.whenDispatchingAction(
        () => ProfilModifieAction(
          loginMode: LoginMode.POLE_EMPLOI,
          accompagnementAvant: Accompagnement.ftEspaceCandidat,
          accompagnement: Accompagnement.ftDemandeurDEmploi,
        ),
      );

      test('met à jour l’utilisateur (menu, Agenda) et annonce le changement', () async {
        sut.givenStore =
            givenState() //
                .loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat)
                .store((f) => {f.changementProfilRepository = repository});

        await sut.thenExpectAtSomePoint(
          _annonceAvecUtilisateur(ChangementProfil.devenuDemandeurEmploi, Accompagnement.ftDemandeurDEmploi),
        );
        verify(() => repository.save(ChangementProfil.devenuDemandeurEmploi)).called(1);
      });
    });

    group('quand le profil passe de demandeur d’emploi à espace candidat (cas 2)', () {
      sut.whenDispatchingAction(
        () => ProfilModifieAction(
          loginMode: LoginMode.POLE_EMPLOI,
          accompagnementAvant: Accompagnement.ftDemandeurDEmploi,
          accompagnement: Accompagnement.ftEspaceCandidat,
        ),
      );

      test('masque l’Agenda et annonce le changement', () async {
        sut.givenStore =
            givenState() //
                .loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftDemandeurDEmploi)
                .store((f) => {f.changementProfilRepository = repository});

        await sut.thenExpectAtSomePoint(
          _annonceAvecUtilisateur(ChangementProfil.devenuEspaceCandidat, Accompagnement.ftEspaceCandidat),
        );
      });
    });

    group('quand un autre changement de profil survient', () {
      sut.whenDispatchingAction(
        () => ProfilModifieAction(
          loginMode: LoginMode.POLE_EMPLOI,
          accompagnementAvant: Accompagnement.ftEspaceCandidat,
          accompagnement: Accompagnement.cej,
        ),
      );

      test('met à jour l’utilisateur sans rien annoncer', () async {
        sut.givenStore =
            givenState() //
                .loggedInUser(loginMode: LoginMode.POLE_EMPLOI, accompagnement: Accompagnement.ftEspaceCandidat)
                .store((f) => {f.changementProfilRepository = repository});

        await sut.thenExpectAtSomePoint(_utilisateurAvec(Accompagnement.cej));
        verifyNever(() => repository.save(any()));
      });
    });

    group('au login, quand un changement n’a pas encore été vu', () {
      sut.whenDispatchingAction(
        () => LoginSuccessAction(
          User(
            id: 'id',
            firstName: 'F',
            lastName: 'L',
            email: null,
            loginMode: LoginMode.POLE_EMPLOI,
            accompagnement: Accompagnement.ftEspaceCandidat,
          ),
        ),
      );

      test('l’annonce à nouveau', () async {
        when(() => repository.get()).thenAnswer((_) async => ChangementProfil.devenuEspaceCandidat);
        sut.givenStore = givenState().store((f) => {f.changementProfilRepository = repository});

        await sut.thenExpectAtSomePoint(_annonce(ChangementProfil.devenuEspaceCandidat));
      });
    });

    group('quand le jeune a vu l’annonce', () {
      sut.whenDispatchingAction(() => ChangementProfilVuAction());

      test('ne l’affiche plus et l’oublie', () async {
        sut.givenStore =
            givenState() //
                .copyWith(
                  changementProfilState: ChangementProfilState(aAnnoncer: ChangementProfil.devenuDemandeurEmploi),
                )
                .store((f) => {f.changementProfilRepository = repository});

        await sut.thenExpectAtSomePoint(
          StateIs<AppState>((state) => state, (state) => expect(state.changementProfilState.aAnnoncer, isNull)),
        );
        verify(() => repository.delete()).called(1);
      });
    });
  });
}

Matcher _annonce(ChangementProfil changement) {
  return StateIs<AppState>((state) => state, (state) => expect(state.changementProfilState.aAnnoncer, changement));
}

Matcher _annonceAvecUtilisateur(ChangementProfil changement, Accompagnement accompagnement) {
  return StateMatch(
    (state) => state.changementProfilState.aAnnoncer == changement && state.user()?.accompagnement == accompagnement,
  );
}

Matcher _utilisateurAvec(Accompagnement accompagnement) {
  return StateIs<LoginSuccessState>((state) => state.loginState, (state) {
    expect(state.user.accompagnement, accompagnement);
    expect(state.user.loginMode, LoginMode.POLE_EMPLOI);
  });
}
