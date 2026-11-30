import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_details.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_modalite.dart';
import 'package:pass_emploi_app/poc_evenements/demo_evenements_emploi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final maintenant = DateTime(2026, 11, 30, 8);
  late List<PocEvenementDemo> evenements;

  setUp(() async {
    rootBundle.clear();
    Brand.setBrand(Brand.cej);
    evenements = await chargerEvenementsDemo(maintenant: maintenant);
  });

  List<String> ids(Map<String, dynamic> reponse) =>
      (reponse['results'] as List).map((evenement) => (evenement as Map)['id'] as String).toList();

  int total(Map<String, dynamic> reponse) => (reponse['pagination'] as Map)['total'] as int;

  test('le jeu de démo contient 38 événements, aux identifiants uniques', () {
    expect(evenements, hasLength(38));
    expect(evenements.map((evenement) => evenement.id).toSet(), hasLength(38));
  });

  test('les dates sont relatives au jour de la démo, à l’heure locale indiquée', () {
    final jobDating = evenements.firstWhere((evenement) => evenement.id == 'poc-ev-01');

    expect(jobDating.debut, DateTime(2026, 12, 4, 9));
    expect(jobDating.fin, DateTime(2026, 12, 4, 15));
  });

  group('« Près de chez moi »', () {
    test('par défaut : en présentiel, à 10 km au plus de Lille, du plus proche dans le temps au plus lointain', () {
      final reponse = rechercherEvenementsDemo(evenements, {'limit': '50'});

      expect(total(reponse), 16);
      expect(ids(reponse), isNot(contains('poc-ev-05')));
      expect(ids(reponse), isNot(contains('poc-ev-31')));
      expect(ids(reponse).first, 'poc-ev-06');
    });

    test('le rayon élargit la recherche', () {
      expect(total(rechercherEvenementsDemo(evenements, {'rayon': '30'})), 20);
      expect(total(rechercherEvenementsDemo(evenements, {'rayon': '50'})), 22);
    });

    test('type, objectif et secteur filtrent vraiment', () {
      expect(ids(rechercherEvenementsDemo(evenements, {'typeEvenement': '18'})), [
        'poc-ev-15',
        'poc-ev-01',
        'poc-ev-08',
        'poc-ev-10',
      ]);
      expect(ids(rechercherEvenementsDemo(evenements, {'objectifs': '38'})), ['poc-ev-01', 'poc-ev-08']);
      // Le commerce, plus les événements multisectoriels de recrutement ou de découverte (règle de France Travail).
      expect(ids(rechercherEvenementsDemo(evenements, {'secteurActivite': 'D'})).toSet(), {
        'poc-ev-01',
        'poc-ev-02',
        'poc-ev-07',
        'poc-ev-10',
        'poc-ev-14',
      });
    });
  });

  group('« À distance »', () {
    test('toute la France : les événements en ligne, y compris ceux en présentiel et en ligne', () {
      final reponse = rechercherEvenementsDemo(evenements, {'perimetre': 'france', 'modalite': 'ADIST', 'limit': '50'});

      expect(total(reponse), 17);
      expect(ids(reponse), contains('poc-ev-02'));
      expect(ids(reponse), contains('poc-ev-38'));
    });

    test('le public « Jeunes » garde les événements qui leur sont ouverts', () {
      final reponse = rechercherEvenementsDemo(evenements, {'perimetre': 'france', 'publics': '1', 'limit': '50'});

      expect(total(reponse), 9);
    });
  });

  test('pagination : page et limite, total de toutes les pages', () {
    final page2 = rechercherEvenementsDemo(evenements, {'page': '2', 'limit': '5'});

    expect(ids(page2), hasLength(5));
    expect(total(page2), 16);
    expect(ids(page2).first, ids(rechercherEvenementsDemo(evenements, {'limit': '50'}))[5]);
  });

  group('réponses simulées', () {
    RequestOptions requete(String chemin, {Map<String, dynamic>? parametres, String methode = 'GET'}) {
      return RequestOptions(
        baseUrl: 'https://api.test',
        path: chemin,
        method: methode,
        queryParameters: parametres,
      );
    }

    test('la liste se lit avec le modèle de l’app, dates comprises', () async {
      final reponse = await pocEvenementsEmploiDemoResponse(
        requete('/evenements-emploi', parametres: {'perimetre': 'france', 'modalite': 'ADIST', 'limit': '50'}),
      );

      final premier = JsonEvenementEmploi.fromJson((reponse!.data['results'] as List).first).toEvenementEmploi();
      expect(premier.id, 'poc-ev-42');
      expect(premier.modalites, [EvenementEmploiModalite.aDistance]);
      expect(premier.dateDebut.hour, 11);
      expect(premier.publics, ['Jeunes']);
      expect(premier.operations, ['1 jeune 1 solution']);
    });

    test('la fiche donne les horaires, les places, les entreprises et les offres liées', () async {
      final reponse = await pocEvenementsEmploiDemoResponse(requete('/evenements-emploi/poc-ev-01'));

      final fiche = EvenementEmploiDetails.fromJson(reponse!.data);
      expect(fiche.sessions, hasLength(3));
      expect(fiche.sessions.first.debut.hour, 9);
      expect(fiche.sessions[1].placesRestantes, 0);
      expect(fiche.places?.restantesPresentiel, 8);
      expect(fiche.intervenants.map((intervenant) => intervenant.nom), contains('Les Halles du Nord'));
      expect(fiche.offres.first.id, 'POCEV-OFFRE-1');
      expect(fiche.organisateur, 'France Travail');
      expect(fiche.ville, 'Lille');
    });

    test('une offre liée s’ouvre avec la fiche d’offre de la démo, à Lille', () async {
      final reponse = await pocEvenementsEmploiDemoResponse(requete('/offres-emploi/POCEV-OFFRE-2'));

      final data = reponse!.data['data'] as Map<String, dynamic>;
      expect(reponse.data['id'], 'POCEV-OFFRE-2');
      expect(data['intitule'], 'Hôte / Hôtesse de caisse (H/F)');
      expect((data['entreprise'] as Map)['nom'], 'Maxi Marché');
      expect((data['lieuTravail'] as Map)['libelle'], "59 - VILLENEUVE D'ASCQ");
      expect(data.containsKey('contact'), isFalse);
    });

    test('un identifiant inconnu ou une écriture laissent la main au reste de la démo', () async {
      expect(await pocEvenementsEmploiDemoResponse(requete('/evenements-emploi/106757')), isNull);
      expect(await pocEvenementsEmploiDemoResponse(requete('/evenements-emploi', methode: 'POST')), isNull);
      expect(await pocEvenementsEmploiDemoResponse(requete('/offres-emploi')), isNull);
      expect(await pocEvenementsEmploiDemoResponse(requete('/offres-emploi/133FCMF')), isNull);
    });
  });
}
