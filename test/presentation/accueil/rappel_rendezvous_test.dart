import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/accueil/accueil.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/presentation/accueil/invite_accueil_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

import '../../doubles/fixtures.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  final date = DateTime(2100);
  final rdv = mockRendezvous(date: date);
  final milo = givenState(configuration()).loggedInMiloUser();
  RappelRendezvous? rappel(AppState state, Accueil accueil) =>
      InviteAccueilViewModel.create(state.withPlanActionFonctionnalite().withAccueilMiloSuccess(accueil).store())
          .rappel;

  test('un seul rappel, le plus proche entre rendez-vous et session, priorité à la session à égalité', () {
    final later = mockSessionMilo(dateDeDebut: DateTime(2101));
    expect(rappel(milo, Accueil(prochainRendezVous: rdv, prochaineSessionMilo: later)), (
      rendezvous: rdv,
      isSession: false,
    ));
    final session = mockSessionMilo(dateDeDebut: date);
    expect(rappel(milo, Accueil(prochainRendezVous: rdv, prochaineSessionMilo: session)), (
      rendezvous: session.toRendezVous,
      isSession: true,
    ));
  });
  test('ne propose pas de rendez-vous passé, annulé ou absent', () {
    expect(rappel(milo, Accueil(prochainRendezVous: mockRendezvous(date: date, isAnnule: true))), isNull);
    expect(
      rappel(
        milo,
        Accueil(
          prochainRendezVous: mockRendezvous(date: DateTime(2000)),
          prochaineSessionMilo: mockSessionMilo(dateDeDebut: DateTime(2000)),
        ),
      ),
      isNull,
    );
    expect(rappel(milo, Accueil()), isNull);
  });
  test('ignore un candidat obsolète sans masquer l’autre', () {
    final session = mockSessionMilo(dateDeDebut: date);
    final annule = mockRendezvous(date: DateTime(2099), isAnnule: true);
    expect(rappel(milo, Accueil(prochainRendezVous: annule, prochaineSessionMilo: session))?.isSession, isTrue);
    final passee = mockSessionMilo(dateDeDebut: DateTime(2000));
    expect(rappel(milo, Accueil(prochainRendezVous: rdv, prochaineSessionMilo: passee))?.rendezvous, rdv);
  });

  test('réservé à CEJ avec suivi', () {
    final accueil = Accueil(prochainRendezVous: rdv);
    expect(rappel(milo.loggedInPoleEmploiUser(), accueil), isNotNull);
    expect(rappel(givenPassEmploiState(), accueil), isNull);
    expect(rappel(milo.loggedInUser(loginMode: LoginMode.INVITE), accueil), isNull);
    expect(rappel(milo.loggedInUser(accompagnement: Accompagnement.avenirPro), accueil), isNull);
    expect(rappel(milo.loggedInUser(accompagnement: Accompagnement.ftEspaceCandidat), accueil), isNull);
  });
}
