import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/evenement_emploi/details/evenement_emploi_details_state.dart';
import 'package:pass_emploi_app/features/recherche/evenement_emploi/evenement_emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_details.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_modalite.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_places.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_type.dart';
import 'package:pass_emploi_app/pages/events_tab_page.dart';
import 'package:pass_emploi_app/poc_evenements/filtres_poc_evenements.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/presentation/evenement_emploi/evenement_emploi_details_page_view_model.dart';
import 'package:pass_emploi_app/presentation/evenement_emploi/evenement_emploi_filtres_view_model.dart';
import 'package:pass_emploi_app/presentation/evenement_emploi/evenement_emploi_item_view_model.dart';
import 'package:pass_emploi_app/presentation/events/event_tab_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_tertiary_navigation.dart';

import '../doubles/fixtures.dart';
import '../dsl/app_state_dsl.dart';

void main() {
  group('correctifs pour tous les comptes', () {
    test('« à distance » avec accent, tel que France Travail l’écrit, est reconnu', () {
      expect(EvenementEmploiModalite.from('à distance'), EvenementEmploiModalite.aDistance);
      expect(EvenementEmploiModalite.from('a distance'), EvenementEmploiModalite.aDistance);
      expect(EvenementEmploiModalite.from('En physique'), EvenementEmploiModalite.enPhysique);
      expect(EvenementEmploiModalite.from('autre'), isNull);
    });

    test('les libellés de types de France Travail retrouvent leur pictogramme', () {
      expect(evenementEmploiTypeFromLabel('Job dating'), EvenementEmploiType.jobDating);
      expect(evenementEmploiTypeFromLabel("Visites d'entreprise"), EvenementEmploiType.visiteEntreprise);
      expect(evenementEmploiEmoji('Job dating'), '💼');
      expect(evenementEmploiEmoji('Permanence'), '🙋');
      expect(evenementEmploiEmojiBackground('Permanence'), DsfrColors.yellowTournesol950);
      expect(evenementEmploiEmoji('Inconnu'), evenementEmploiDefaultEmoji);
    });

    test('les places se lisent avec la coquille de notre API (« Distancel »)', () {
      final places = EvenementEmploiPlaces.fromJson({
        'nombrePlacesTotalPresentiel': 12,
        'nombreInscritsPresentiel': 12,
        'nombrePlacesTotalDistancel': 30,
        'nombreInscritsDistancel': 10,
      })!;

      expect(places.restantesPresentiel, 0);
      expect(places.restantesDistance, 20);
      expect(places.complet, isFalse);
      expect(EvenementEmploiPlaces.fromJson(<String, dynamic>{}), isNull);
    });
  });

  group('carte', () {
    EvenementEmploi evenement({
      List<EvenementEmploiModalite> modalites = const [EvenementEmploiModalite.enPhysique],
      String ville = 'Lyon',
      String codePostal = '69003',
      List<String> publics = const [],
      List<String> operations = const [],
      EvenementEmploiPlaces? places,
    }) {
      return EvenementEmploi(
        id: 'id',
        type: 'Job dating',
        titre: 'titre',
        ville: ville,
        codePostal: codePostal,
        dateDebut: DateTime(2026, 12, 4, 9),
        dateFin: DateTime(2026, 12, 4, 12),
        modalites: modalites,
        publics: publics,
        operations: operations,
        places: places,
      );
    }

    test('un événement en ligne affiche « En ligne » et la ville de l’organisateur, pas un faux lieu', () {
      final vm = EvenementEmploiItemViewModel.create(
        evenement(modalites: [EvenementEmploiModalite.aDistance], ville: 'Nancy', codePostal: '54100'),
      );

      expect(vm.modaliteLabel, PocEvenementsStrings.enLigne);
      expect(vm.enLigneSeulement, isTrue);
      expect(vm.locationLabel, 'En ligne · organisé à Nancy (54)');
    });

    test('un événement en présentiel et en ligne garde son lieu', () {
      final vm = EvenementEmploiItemViewModel.create(
        evenement(modalites: [EvenementEmploiModalite.enPhysique, EvenementEmploiModalite.aDistance]),
      );

      expect(vm.modaliteLabel, PocEvenementsStrings.enPresentielEtEnLigne);
      expect(vm.locationLabel, '69003 Lyon');
    });

    test('outre-mer : le département a 3 chiffres', () {
      final vm = EvenementEmploiItemViewModel.create(
        evenement(modalites: [EvenementEmploiModalite.aDistance], ville: 'Saint-Denis', codePostal: '97490'),
      );

      expect(vm.locationLabel, 'En ligne · organisé à Saint-Denis (974)');
    });

    test('étiquettes « Jeunes » et « 1 jeune 1 solution », et places quand il en reste peu', () {
      final vm = EvenementEmploiItemViewModel.create(
        evenement(
          publics: ['Tout public', 'Jeunes'],
          operations: ['1 jeune 1 solution'],
          places: const EvenementEmploiPlaces(
            totalPresentiel: 10,
            inscritsPresentiel: 7,
            totalDistance: 0,
            inscritsDistance: 0,
          ),
        ),
      );

      expect(vm.etiquettes, [PocEvenementsStrings.etiquetteJeunes, PocEvenementsStrings.etiquette1jeune1solution]);
      expect(vm.placesLabel, 'Plus que 3 places');
      expect(
        EvenementEmploiItemViewModel.create(
          evenement(
            places: const EvenementEmploiPlaces(
              totalPresentiel: 5,
              inscritsPresentiel: 5,
              totalDistance: 0,
              inscritsDistance: 0,
            ),
          ),
        ).placesLabel,
        PocEvenementsStrings.complet,
      );
      expect(
        EvenementEmploiItemViewModel.create(
          evenement(
            places: const EvenementEmploiPlaces(
              totalPresentiel: 50,
              inscritsPresentiel: 5,
              totalDistance: 0,
              inscritsDistance: 0,
            ),
          ),
        ).placesLabel,
        isNull,
      );
    });
  });

  group('fiche', () {
    EvenementEmploiDetails fiche({
      List<EvenementEmploiModalite> modalites = const [EvenementEmploiModalite.enPhysique],
      List<EvenementEmploiSession> sessions = const [],
      EvenementEmploiPlaces? places,
      double? latitude,
      double? longitude,
    }) {
      return EvenementEmploiDetails(
        id: 'id',
        ville: 'Bordeaux',
        codePostal: '33000',
        description: 'description',
        titre: 'titre',
        typeEvenement: 'Job dating',
        dateTimeDebut: DateTime(2026, 12, 8, 9),
        dateTimeFin: DateTime(2026, 12, 8, 10, 20),
        url: 'https://mesevenementsemploi.francetravail.fr',
        modalites: modalites,
        sessions: sessions,
        places: places,
        latitude: latitude,
        longitude: longitude,
        organisateur: 'France Travail',
        etablissement: 'Agence BORDEAUX BASTIDE',
      );
    }

    EvenementEmploiDetailsPageViewModel vue(EvenementEmploiDetails details) {
      final store = givenState()
          .loggedInPoleEmploiUser()
          .copyWith(evenementEmploiDetailsState: EvenementEmploiDetailsSuccessState(details))
          .store();
      return EvenementEmploiDetailsPageViewModel.create(store);
    }

    test('plusieurs horaires : un créneau par ligne, avec ses places', () {
      final vm = vue(
        fiche(
          sessions: [
            EvenementEmploiSession(
              debut: DateTime(2026, 12, 8, 9),
              fin: DateTime(2026, 12, 8, 9, 20),
              placesRestantes: 1,
            ),
            EvenementEmploiSession(
              debut: DateTime(2026, 12, 8, 9, 30),
              fin: DateTime(2026, 12, 8, 9, 50),
              placesRestantes: 0,
            ),
          ],
        ),
      );

      expect(vm.heure, PocEvenementsStrings.plusieursHoraires);
      expect(vm.sessions, ['mardi 8 décembre · 09h - 09h20 · 1 place', 'mardi 8 décembre · 09h30 - 09h50 · complet']);
    });

    test('en ligne : pas de lieu ni d’itinéraire, mais la ville de l’organisateur', () {
      final vm = vue(fiche(modalites: [EvenementEmploiModalite.aDistance]));

      expect(vm.lieu, '');
      expect(vm.modaliteLabel, PocEvenementsStrings.enLigne);
      expect(vm.itineraireAdresse, isNull);
      expect(vm.organisation, ['France Travail', 'Agence BORDEAUX BASTIDE', 'Organisé à Bordeaux (33)']);
    });

    test('en présentiel : itinéraire vers les coordonnées, places restantes et compte France Travail', () {
      final vm = vue(
        fiche(
          latitude: 44.8378,
          longitude: -0.5792,
          places: const EvenementEmploiPlaces(
            totalPresentiel: 12,
            inscritsPresentiel: 8,
            totalDistance: 0,
            inscritsDistance: 0,
          ),
        ),
      );

      expect(vm.lieu, '33000 - Bordeaux');
      expect(vm.itineraireAdresse, '44.8378,-0.5792');
      expect(vm.inscription, [
        PocEvenementsStrings.placesPresentiel(4),
        PocEvenementsStrings.inscriptionCompteFranceTravail,
      ]);
    });

    test('complet : inscription sur liste d’attente', () {
      final vm = vue(
        fiche(
          places: const EvenementEmploiPlaces(
            totalPresentiel: 10,
            inscritsPresentiel: 10,
            totalDistance: 0,
            inscritsDistance: 0,
          ),
        ),
      );

      expect(vm.inscription.first, PocEvenementsStrings.completListeAttente);
    });

    test('la fiche lue depuis l’API garde ses modalités, son déroulement et ses places', () {
      final vm = vue(mockEvenementEmploiDetailsLuDepuisLApi());

      expect(vm.deroulement, startsWith('- Présentation'));
      expect(vm.inscription.first, PocEvenementsStrings.placesPresentiel(4));
      expect(vm.itineraireAdresse, '48.98797607421875,2.2566587924957275');
    });
  });

  group('onglets et filtres du mode démo', () {
    test('hors démo : les onglets ne changent pas', () {
      final vm = EventsTabPageViewModel.create(givenState().loggedInPoleEmploiUser().store());

      expect(vm.tabs, [EventTab.rechercheExternes]);
      expect(vm.ongletsPoc, isFalse);
    });

    test('en démo : « Près de moi » et « À distance », après « Ma Mission Locale » pour un jeune ML', () {
      final ft = EventsTabPageViewModel.create(givenState().loggedInPoleEmploiUser().withDemoMode().store());
      final ml = EventsTabPageViewModel.create(givenState().loggedInMiloUser().withDemoMode().store());

      expect(ft.tabs, [EventTab.rechercheExternes, EventTab.aDistance]);
      expect(ft.ongletsPoc, isTrue);
      expect(ml.tabs, [EventTab.maMissionLocale, EventTab.rechercheExternes, EventTab.aDistance]);
    });

    testWidgets('en démo Mission Locale : 3 onglets en 14 px, pour tenir sur une ligne même sur un petit téléphone', (
      tester,
    ) async {
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: givenState().loggedInMiloUser().withDemoMode().succeedEventList().spyStore(),
          child: MaterialApp(home: EventsTabPage()),
        ),
      );

      final onglets = tester.widget<DsfrTertiaryNavigation>(find.byType(DsfrTertiaryNavigation));
      expect(onglets.labels, ['Ma Mission Locale', 'Près de moi', 'À distance']);
      expect(onglets.compact, isTrue);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('en démo France Travail : 2 onglets, à la taille habituelle (16 px)', (tester) async {
      await tester.pumpWidget(
        StoreProvider<AppState>(
          store: givenState().loggedInPoleEmploiUser().withDemoMode().spyStore(),
          child: MaterialApp(home: EventsTabPage()),
        ),
      );

      final onglets = tester.widget<DsfrTertiaryNavigation>(find.byType(DsfrTertiaryNavigation));
      expect(onglets.labels, ['Près de moi', 'À distance']);
      expect(onglets.compact, isFalse);
      await tester.pump(const Duration(seconds: 1));
    });

    test('les filtres du POC ne s’affichent qu’en démo, rayon de 10 km par défaut', () {
      final horsDemo = EvenementEmploiFiltresViewModel.create(givenState().loggedInPoleEmploiUser().store());
      final demo = EvenementEmploiFiltresViewModel.create(givenState().loggedInPoleEmploiUser().withDemoMode().store());

      expect(horsDemo.afficherFiltresPoc, isFalse);
      expect(demo.afficherFiltresPoc, isTrue);
      expect(demo.initialRayon, rayonParDefautKm);
      expect(demo.publicsFiltres.map((option) => option.value), PublicEvenement.values);
    });

    test('les filtres du POC partent en paramètres seulement quand ils sont choisis', () {
      final filtres = EvenementEmploiFiltresRecherche.withFiltres(
        rayon: 30,
        publics: [PublicEvenement.jeunes, PublicEvenement.sansDiplome],
        objectifs: [ObjectifEvenement.recrutementSansCv],
      );

      expect(codesEnTexte(filtres.publics!.map((public) => public.code)), '1,3');
      expect(
        const PocFiltresADistance(
          publics: [PublicEvenement.jeunes],
          objectifs: [ObjectifEvenement.sInformer],
        ).parametres(),
        {'publics': '1', 'objectifs': '40'},
      );
      expect(const PocFiltresADistance().parametres(), isEmpty);
    });
  });
}
