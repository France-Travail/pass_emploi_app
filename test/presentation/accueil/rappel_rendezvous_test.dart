import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pass_emploi_app/models/accueil/accueil.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/models/rendezvous.dart';
import 'package:pass_emploi_app/presentation/accueil/invite_accueil_view_model.dart';
import 'package:pass_emploi_app/presentation/accueil/rappel_rendezvous_view_model.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_state_source.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

import '../../doubles/fixtures.dart';
import '../../dsl/app_state_dsl.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));
  final date = DateTime(2100, 9, 25, 14, 30);
  final rdv = mockRendezvous(id: 'entretien', date: date);
  final milo = givenState(configuration()).loggedInMiloUser();
  RappelRendezvousViewModel? rappel(AppState state, Accueil accueil) {
    final store = state.withPlanActionFonctionnalite().withAccueilMiloSuccess(accueil).store();
    return InviteAccueilViewModel.create(store).rappel;
  }

  test('choisit le rendez-vous avant la session, tant que les données du rappel sont disponibles', () {
    final later = mockSessionMilo(dateDeDebut: DateTime(2101));
    final accueil = Accueil(prochainRendezVous: rdv, prochaineSessionMilo: later);
    final vm = rappel(milo, accueil)!;
    expect(vm.id, 'entretien');
    expect(vm.source, RendezvousStateSource.accueilProchainRendezvous);
    final state = milo.withPlanActionFonctionnalite().withAccueilMiloSuccess(accueil);
    expect(vm.isAvailable(state), isTrue);
    expect(vm.isAvailable(state.withAccueilMiloSuccess(Accueil())), isFalse);
  });

  test(
    'à égalité la session est prioritaire et son détail reste disponible indépendamment du contenu de l’accueil',
    () {
      final session = mockSessionMilo(id: 'atelier', dateDeDebut: date);
      final vm = rappel(milo, Accueil(prochainRendezVous: rdv, prochaineSessionMilo: session))!;
      expect(vm.source, RendezvousStateSource.sessionMiloDetails);
      expect(vm.id, 'atelier');
      expect(vm.title, 'nomOffre - nomSession');
      expect(vm.isAvailable(milo.withPlanActionFonctionnalite()), isTrue);
      expect(vm.isAvailable(milo), isFalse);
    },
  );

  test('formate la date, le titre et privilégie l’organisme dans le texte et l’annonce', () {
    final rendezvous = mockRendezvous(
      date: date,
      title: '  Entretien  ',
      organism: '  Agence  ',
      modality: 'En présentiel',
      address: 'Paris',
    );
    final vm = rappel(milo, Accueil(prochainRendezVous: rendezvous))!;
    expect(vm.title, 'Entretien');
    expect(vm.weekday, 'sam.');
    expect(vm.day, '25');
    expect(vm.month, 'sept.');
    expect(vm.subtitle, '14h30 · Agence');
    expect(vm.semanticsLabel, 'Ton prochain rendez-vous. Entretien. samedi 25 septembre. 14 heures 30. Agence');
  });

  test('utilise le type si le titre est vide et la modalité avant l’adresse', () {
    final rendezvous = mockRendezvous(
      date: date,
      title: ' ',
      type: const RendezvousType(RendezvousTypeCode.AUTRE, 'Bilan'),
      organism: ' ',
      modality: ' Visio ',
      address: 'Paris',
    );
    final vm = rappel(milo, Accueil(prochainRendezVous: rendezvous))!;
    expect(vm.title, 'Bilan');
    expect(vm.subtitle, '14h30 · Visio');
  });

  test('utilise l’adresse en dernier recours et omet le séparateur sans lieu', () {
    final avecAdresse = mockRendezvous(date: date, modality: ' ', address: ' Paris ');
    expect(rappel(milo, Accueil(prochainRendezVous: avecAdresse))!.subtitle, '14h30 · Paris');
    final sansLieu = mockRendezvous(date: DateTime(2100, 9, 25, 14), title: 'Bilan', address: ' ');
    final vm = rappel(milo, Accueil(prochainRendezVous: sansLieu))!;
    expect(vm.subtitle, '14h');
    expect(vm.semanticsLabel, 'Ton prochain rendez-vous. Bilan. samedi 25 septembre. 14 heures');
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
    expect(rappel(milo, Accueil(prochainRendezVous: annule, prochaineSessionMilo: session))?.id, session.id);
    final passee = mockSessionMilo(dateDeDebut: DateTime(2000));
    expect(rappel(milo, Accueil(prochainRendezVous: rdv, prochaineSessionMilo: passee))?.id, rdv.id);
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
