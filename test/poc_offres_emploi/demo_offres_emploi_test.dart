import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/models/brand.dart';
import 'package:pass_emploi_app/poc_offres_emploi/demo_offres_emploi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final maintenant = DateTime.utc(2026, 11, 30, 12);

  PocOffreDemo offre(
    String id, {
    required int jours,
    String type = 'CDI',
    String duree = 'Temps plein',
    bool debutant = false,
    bool sansDiplome = false,
    int distanceKm = 5,
    int rang = 0,
  }) {
    return PocOffreDemo(
      id: id,
      liste: {
        'id': id,
        'typeContrat': type,
        'duree': duree,
        'debutantAccepte': debutant,
        'dateCreation': maintenant.subtract(Duration(days: jours)).toIso8601String(),
      },
      detail: {},
      distanceKm: distanceKm,
      rangPertinence: rang,
      sansDiplomeNiExperience: sansDiplome,
    );
  }

  final offres = [
    offre('A', jours: 10, debutant: true, sansDiplome: true, distanceKm: 12, rang: 2),
    offre('B', jours: 0, type: 'LIB', distanceKm: 3, rang: 1),
    offre('C', jours: 2, type: 'CDD', duree: 'Temps partiel', debutant: true, distanceKm: 8, rang: 0),
    offre('D', jours: 20, type: 'MIS', sansDiplome: true, distanceKm: 25, rang: 3),
  ];

  List<String> ids(Map<String, dynamic> reponse) =>
      (reponse['results'] as List).map((offre) => (offre as Map)['id'] as String).toList();

  group('rechercherOffresDemo', () {
    test('sans filtre : toutes les offres, les plus récentes d’abord, avec le total', () {
      final reponse = rechercherOffresDemo(offres, {}, maintenant: maintenant);

      expect(ids(reponse), ['B', 'C', 'A', 'D']);
      expect(reponse['pagination'], {'page': 1, 'limit': 50, 'total': 4});
    });

    test('filtres existants : débutant accepté, contrat, temps de travail, rayon', () {
      expect(ids(rechercherOffresDemo(offres, {'debutantAccepte': 'true'}, maintenant: maintenant)), ['C', 'A']);
      expect(ids(rechercherOffresDemo(offres, {'contrat': ['autre']}, maintenant: maintenant)), ['B']);
      expect(
        ids(rechercherOffresDemo(offres, {'contrat': ['CDI', 'CDD-interim-saisonnier']}, maintenant: maintenant)),
        ['C', 'A', 'D'],
      );
      expect(ids(rechercherOffresDemo(offres, {'duree': ['2']}, maintenant: maintenant)), ['C']);
      expect(ids(rechercherOffresDemo(offres, {'commune': '69123', 'rayon': '10'}, maintenant: maintenant)), ['B', 'C']);
    });

    test('filtres du POC : date de publication et métiers sans diplôme ni expérience', () {
      expect(ids(rechercherOffresDemo(offres, {'publieeDepuis': '3'}, maintenant: maintenant)), ['B', 'C']);
      expect(ids(rechercherOffresDemo(offres, {'publieeDepuis': '1'}, maintenant: maintenant)), ['B']);
      expect(ids(rechercherOffresDemo(offres, {'sansDiplomeNiExperience': 'true'}, maintenant: maintenant)), ['A', 'D']);
    });

    test('tri : pertinence, puis distance', () {
      expect(ids(rechercherOffresDemo(offres, {'tri': 'pertinentes'}, maintenant: maintenant)), ['C', 'B', 'A', 'D']);
      expect(ids(rechercherOffresDemo(offres, {'tri': 'proches'}, maintenant: maintenant)), ['B', 'C', 'A', 'D']);
    });

    test('pagination : page et limite, total de toutes les pages', () {
      final reponse = rechercherOffresDemo(offres, {'page': '2', 'limit': '3'}, maintenant: maintenant);

      expect(ids(reponse), ['D']);
      expect(reponse['pagination'], {'page': 2, 'limit': 3, 'total': 4});
    });
  });

  test('remplacerDatesRelatives : <NOW_LESS_N> devient une date UTC d’il y a N jours', () {
    expect(remplacerDatesRelatives('"<NOW_LESS_3>"', maintenant), '"${DateTime.utc(2026, 11, 27, 12).toIso8601String()}"');
  });

  group('jeu de démo et réponses simulées', () {
    setUp(() {
      rootBundle.clear();
      Brand.setBrand(Brand.cej);
    });

    test('le jeu de démo contient 50 offres datées', () async {
      final offresDemo = await chargerOffresDemo(maintenant: maintenant);

      expect(offresDemo.length, 50);
      expect(offresDemo.every((offre) => offre.datePublication.isBefore(maintenant.add(const Duration(minutes: 1)))), isTrue);
      expect(offresDemo.where((offre) => offre.liste['typeContrat'] == 'LIB').length, 1);
    });

    test('la liste répond avec le total ; les favoris gardent leur fichier', () async {
      final liste = await pocOffresEmploiDemoResponse(RequestOptions(path: 'https://api/offres-emploi', method: 'GET'));
      final favoris = await pocOffresEmploiDemoResponse(
        RequestOptions(path: 'https://api/jeunes/1/favoris/offres-emploi', method: 'GET'),
      );

      expect((liste!.data as Map)['pagination'], {'page': 1, 'limit': 50, 'total': 50});
      expect(favoris, isNull);
    });

    test('l’alternance a ses propres offres : 8 alternances en logistique, sans vraie entreprise', () async {
      final reponse = await pocOffresEmploiDemoResponse(
        RequestOptions(path: 'https://api/offres-emploi', method: 'GET', queryParameters: {'alternance': 'true'}),
      );

      final data = reponse!.data as Map<String, dynamic>;
      expect(data['pagination'], {'page': 1, 'limit': 50, 'total': 8});
      final offres = (data['results'] as List).cast<Map<String, dynamic>>();
      expect(offres.every((offre) => offre['alternance'] == true), isTrue);
      expect(offres.every((offre) => offre['nomEntreprise'] == 'Entreprise de démonstration'), isTrue);
      expect(offres.first['titre'], 'Cariste en alternance (H/F)');
      expect((offres.first['localisation'] as Map)['nom'], '59 - LESQUIN');
    });

    test('la recherche préparée par Lumo (Lille, 30 km, parues cette semaine) : les 5 nouvelles alternances', () async {
      final reponse = await pocOffresEmploiDemoResponse(
        RequestOptions(
          path: 'https://api/offres-emploi',
          method: 'GET',
          queryParameters: {
            'alternance': 'true',
            'q': 'cariste',
            'commune': '59350',
            'rayon': '30',
            'publieeDepuis': '7',
          },
        ),
      );

      // Ni l'offre de Dunkerque (trop loin), ni celles de Lille et d'Hénin-Beaumont (parues il y a plus de 7 jours).
      expect(ids(reponse!.data as Map<String, dynamic>), ['DEMOALT1', 'DEMOALT2', 'DEMOALT3', 'DEMOALT4', 'DEMOALT5']);
    });

    test('la fiche d’une alternance de démo : un contrat d’apprentissage, sans contact', () async {
      final reponse = await pocOffresEmploiDemoResponse(
        RequestOptions(path: 'https://api/offres-emploi/DEMOALT1', method: 'GET'),
      );

      final data = (reponse!.data as Map)['data'] as Map;
      expect(data['intitule'], 'Cariste en alternance (H/F)');
      expect(data['alternance'], isTrue);
      expect(data['natureContrat'], 'Contrat apprentissage');
      expect((data['entreprise'] as Map)['nom'], 'Entreprise de démonstration');
      expect(data.containsKey('contact'), isFalse);
      expect(data.containsKey('agence'), isFalse);
    });

    test('la fiche d’une offre de démo reprend ses informations, sans contact', () async {
      final reponse = await pocOffresEmploiDemoResponse(
        RequestOptions(path: 'https://api/offres-emploi/DEMOLIB1', method: 'GET'),
      );

      final data = (reponse!.data as Map)['data'] as Map;
      expect(data['intitule'], 'Conseiller / Conseillère de vente indépendant (H/F)');
      expect(data['typeContratLibelle'], 'Profession libérale');
      expect(data.containsKey('contact'), isFalse);
      expect(data.containsKey('agence'), isFalse);
      expect(
        await pocOffresEmploiDemoResponse(RequestOptions(path: 'https://api/offres-emploi/INCONNUE', method: 'GET')),
        isNull,
      );
    });
  });
}
