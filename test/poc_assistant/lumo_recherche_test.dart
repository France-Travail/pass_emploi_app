import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/criteres_recherche_persist/criteres_recherche_persist_state.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_criteres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/recherche_actions.dart';
import 'package:pass_emploi_app/features/recherche/service_civique/service_civique_criteres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/service_civique/service_civique_filtres_recherche.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/criteres_recherche_utilisateur.dart';
import 'package:pass_emploi_app/models/location.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_recherche.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:redux/redux.dart';

import '../doubles/fixtures.dart';
import '../dsl/app_state_dsl.dart';

// Lumo : « J'ai préparé ta recherche ». La carte ne remplit l'écran de recherche de l'app qu'avec une commune que
// l'app connaît déjà pour ce jeune ; sinon elle ouvre la page de recherche, vide.
void main() {
  const lille = QuestionnaireCommune(
    code: '59350',
    nom: 'Lille',
    codePostal: '59000',
    latitude: 50.63,
    longitude: 3.06,
  );
  const paris14 = QuestionnaireCommune(code: '75114', nom: 'Paris 14e Arrondissement', codePostal: '75014');
  const saintEtienne = QuestionnaireCommune(code: '42218', nom: 'Saint-Étienne', codePostal: '42000');
  final roubaix = Location(libelle: 'Roubaix', code: '59512', type: LocationType.COMMUNE, codePostal: '59100');
  final nord = Location(libelle: 'Nord', code: '59', type: LocationType.DEPARTMENT);

  final actions = <dynamic>[];

  /// Un magasin qui retient ce qui lui est envoyé, sans rien en faire.
  Store<AppState> magasin({
    QuestionnaireCommune? habitation,
    QuestionnaireCommune? villeRecherche,
    Location? derniereRecherche,
    int? dernierRayon,
    Brand marque = Brand.cej,
  }) {
    actions.clear();
    final etat = givenState(configuration(brand: marque))
        .loggedInPoleEmploiUser()
        .withDemoMode()
        .withOnboardingQuestionnaire(
          finished: true,
          answers: OnboardingQuestionnaireAnswers(habitation: habitation, villeRecherche: villeRecherche),
        )
        .copyWith(
          criteresRecherchePersistState: CriteresRecherchePersistSuccessState(
            CriteresRechercheUtilisateur(location: derniereRecherche, rayon: dernierRayon),
          ),
        );
    return Store<AppState>(
      (state, dynamic action) => state,
      initialState: etat,
      middleware: [
        (Store<AppState> store, dynamic action, NextDispatcher next) {
          actions.add(action);
          next(action);
        },
      ],
    );
  }

  PocAssistantRechercheComprise recherche({
    PocAssistantTypeRecherche type = PocAssistantTypeRecherche.offresAlternance,
    String mots = 'cariste',
    String commune = 'Lille',
    int? rayonKm,
    int? publieeDepuisJours,
  }) {
    return PocAssistantRechercheComprise(
      type: type,
      motsCles: mots,
      commune: commune,
      rayonKm: rayonKm,
      publieeDepuisJours: publieeDepuisJours,
    );
  }

  group('la commune de la carte, telle que l’app la connaît', () {
    test('la commune du questionnaire, quelle que soit la façon de l’écrire', () {
      final store = magasin(habitation: lille);

      for (final ecriture in ['Lille', 'lille', 'LILLE', ' Lille ']) {
        final lieu = pocLumoLieu(store, ecriture);
        expect(lieu?.libelle, 'Lille', reason: ecriture);
        expect(lieu?.code, '59350');
        expect(lieu?.type, LocationType.COMMUNE);
        expect(lieu?.codePostal, '59000');
        expect(lieu?.latitude, 50.63);
        expect(lieu?.longitude, 3.06);
      }
    });

    test('accents, tirets et majuscules ne comptent pas', () {
      final store = magasin(habitation: saintEtienne);

      expect(pocLumoLieu(store, 'saint etienne')?.code, '42218');
      expect(pocLumoLieu(store, 'SAINT-ETIENNE')?.code, '42218');
    });

    test('un arrondissement se reconnaît à son nom court comme à son nom complet', () {
      final store = magasin(habitation: paris14);

      expect(pocLumoLieu(store, 'Paris 14e')?.code, '75114');
      expect(pocLumoLieu(store, 'Paris 14e Arrondissement')?.code, '75114');
      // « Paris » tout court n'est pas cet arrondissement.
      expect(pocLumoLieu(store, 'Paris'), isNull);
    });

    test('la ville où le jeune cherche passe avant celle où il habite', () {
      final store = magasin(
        habitation: const QuestionnaireCommune(code: '00000', nom: 'Lille'),
        villeRecherche: lille,
      );

      expect(pocLumoLieu(store, 'Lille')?.code, '59350');
    });

    test('sinon, le lieu de sa dernière recherche, si c’est une commune', () {
      expect(pocLumoLieu(magasin(derniereRecherche: roubaix), 'roubaix'), roubaix);
      expect(pocLumoLieu(magasin(derniereRecherche: nord), 'Nord'), isNull);
    });

    test('une commune que l’app ne connaît pas pour ce jeune : rien', () {
      final store = magasin(habitation: lille, derniereRecherche: roubaix);

      expect(pocLumoLieu(store, 'Tourcoing'), isNull);
      expect(pocLumoLieu(store, ''), isNull);
      expect(pocLumoLieu(store, ' - '), isNull);
    });
  });

  group('la recherche d’offres à lancer', () {
    test('les nouvelles alternances de cariste : mots-clés, commune, 30 km, parues cette semaine', () {
      final store = magasin(habitation: lille);

      final requete = pocLumoRequeteEmploi(store, recherche(rayonKm: 30, publieeDepuisJours: 7))!;

      expect(requete.criteres.keyword, 'cariste');
      expect(requete.criteres.location?.code, '59350');
      expect(requete.criteres.rechercheType, RechercheType.onlyAlternance);
      expect(requete.filtres, EmploiFiltresRecherche.withFiltres(distance: 30, publieeDepuis: 7));
      expect(requete.page, 1);
    });

    test('des offres d’emploi : l’alternance n’est pas imposée', () {
      final requete = pocLumoRequeteEmploi(
        magasin(habitation: lille),
        recherche(type: PocAssistantTypeRecherche.offresEmploi, mots: 'vendeur'),
      )!;

      expect(requete.criteres.rechercheType, RechercheType.offreEmploiAndAlternance);
    });

    test('pass emploi : emploi et alternance se cherchent ensemble', () {
      final requete = pocLumoRequeteEmploi(magasin(habitation: lille, marque: Brand.passEmploi), recherche())!;

      expect(requete.criteres.rechercheType, RechercheType.offreEmploiAndAlternance);
    });

    test('sans rayon sur la carte, celui de la dernière recherche ; sans aucun, pas de filtre', () {
      expect(
        pocLumoRequeteEmploi(magasin(habitation: lille, dernierRayon: 20), recherche())!.filtres,
        EmploiFiltresRecherche.withFiltres(distance: 20),
      );
      expect(pocLumoRequeteEmploi(magasin(habitation: lille), recherche())!.filtres, EmploiFiltresRecherche.noFiltre());
    });

    test('le rayon écrit sur la carte est celui que la recherche appliquera', () {
      expect(pocLumoRayonKm(magasin(habitation: lille, dernierRayon: 20), recherche()), 20);
      expect(pocLumoRayonKm(magasin(habitation: lille, dernierRayon: 20), recherche(rayonKm: 30)), 30);
      expect(pocLumoRayonKm(magasin(habitation: lille), recherche()), isNull);
      // L'app ne connaît pas Tourcoing pour ce jeune : l'écran s'ouvrira vide, la carte ne promet aucun rayon.
      expect(pocLumoRayonKm(magasin(habitation: lille, dernierRayon: 20), recherche(commune: 'Tourcoing')), isNull);
      // Les événements et le service civique n'ont pas de rayon dans l'app.
      expect(
        pocLumoRayonKm(
          magasin(habitation: lille, dernierRayon: 20),
          recherche(type: PocAssistantTypeRecherche.offresServiceCivique),
        ),
        isNull,
      );
    });

    test('un nombre de jours que le filtre de l’app ne connaît pas est laissé de côté', () {
      expect(pocLumoPublieeDepuisAcceptes, [1, 3, 7, 14, 31]);

      final requete = pocLumoRequeteEmploi(magasin(habitation: lille), recherche(publieeDepuisJours: 5))!;

      expect(requete.filtres.publieeDepuis, isNull);
    });

    test('une commune nommée mais inconnue de l’app : l’écran ne se remplit pas', () {
      final store = magasin(habitation: lille);

      expect(pocLumoRequeteEmploi(store, recherche(commune: 'Tourcoing')), isNull);
      expect(pocLumoRecherchePrete(store, recherche(commune: 'Tourcoing')), isFalse);
    });

    test('sans commune sur la carte : les mots-clés, et le lieu de la dernière recherche', () {
      final avecLieu = pocLumoRequeteEmploi(
        magasin(derniereRecherche: roubaix, dernierRayon: 15),
        recherche(commune: ''),
      )!;
      expect(avecLieu.criteres.keyword, 'cariste');
      expect(avecLieu.criteres.location, roubaix);
      expect(avecLieu.filtres.distance, 15);

      // Un département n'a pas de rayon.
      final departement = pocLumoRequeteEmploi(
        magasin(derniereRecherche: nord, dernierRayon: 15),
        recherche(commune: '', rayonKm: 30),
      )!;
      expect(departement.criteres.location, nord);
      expect(departement.filtres.distance, isNull);

      final sansLieu = pocLumoRequeteEmploi(magasin(), recherche(commune: ''))!;
      expect(sansLieu.criteres.location, isNull);
      expect(sansLieu.filtres, EmploiFiltresRecherche.noFiltre());
    });

    test('ni mots-clés ni lieu : rien à remplir', () {
      expect(pocLumoRequeteEmploi(magasin(), recherche(mots: ' ', commune: '')), isNull);
    });

    test('une immersion ou des événements ne se remplissent pas', () {
      final store = magasin(habitation: lille);

      for (final type in [PocAssistantTypeRecherche.immersion, PocAssistantTypeRecherche.evenements]) {
        expect(pocLumoRequeteEmploi(store, recherche(type: type)), isNull, reason: type.name);
        expect(pocLumoRecherchePrete(store, recherche(type: type)), isFalse, reason: type.name);
      }
    });
  });

  group('la recherche de missions de service civique', () {
    test('elle se remplit avec la commune, et seulement avec elle', () {
      final store = magasin(habitation: lille);
      const type = PocAssistantTypeRecherche.offresServiceCivique;

      final requete = pocLumoRequeteServiceCivique(store, recherche(type: type, mots: ''))!;

      expect(requete.criteres.location?.code, '59350');
      expect(requete.filtres, ServiceCiviqueFiltresRecherche.noFiltre());
      expect(pocLumoRecherchePrete(store, recherche(type: type, mots: '')), isTrue);
      expect(pocLumoRequeteServiceCivique(store, recherche(type: type, commune: '')), isNull);
      expect(pocLumoRequeteServiceCivique(store, recherche(type: type, commune: 'Tourcoing')), isNull);
      expect(pocLumoRequeteServiceCivique(store, recherche()), isNull);
    });
  });

  group('lancer la recherche de la carte', () {
    test('des offres : la recherche de l’app part, comme si le jeune l’avait remplie', () {
      final store = magasin(habitation: lille);

      expect(pocLumoLancerRecherche(store, recherche(rayonKm: 30)), isTrue);

      final action = actions.single as RechercheRequestAction<EmploiCriteresRecherche, EmploiFiltresRecherche>;
      expect(action.request, pocLumoRequeteEmploi(store, recherche(rayonKm: 30)));
    });

    test('des missions de service civique', () {
      final store = magasin(habitation: lille);
      final carte = recherche(type: PocAssistantTypeRecherche.offresServiceCivique, mots: '');

      expect(pocLumoLancerRecherche(store, carte), isTrue);

      final action =
          actions.single as RechercheRequestAction<ServiceCiviqueCriteresRecherche, ServiceCiviqueFiltresRecherche>;
      expect(action.request.criteres.location?.code, '59350');
    });

    test('une recherche que l’app ne peut pas remplir : rien ne part', () {
      final store = magasin(habitation: lille);

      expect(pocLumoLancerRecherche(store, recherche(commune: 'Tourcoing')), isFalse);
      expect(pocLumoLancerRecherche(store, recherche(type: PocAssistantTypeRecherche.evenements)), isFalse);

      expect(actions, isEmpty);
    });
  });
}
