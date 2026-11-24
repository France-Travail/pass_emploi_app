import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:pass_emploi_app/poc_orientation/formations.dart';
import 'package:pass_emploi_app/utils/asset_bundle_extensions.dart';

// « Les entreprises du métier près de chez toi », pour une candidature spontanée, sans quitter l'app.
// - Les secteurs (codes NAF) qui embauchent le plus pour chaque métier viennent de La Bonne Boîte (correspondance
//   ROME → NAF de son code source ouvert), rangée dans l'app.
// - Les établissements viennent de l'annuaire des entreprises (données Sirene, API publique sans clé).
// En vrai, l'API La Bonne Boîte classerait les entreprises qui embauchent le plus : notre appli France Travail n'y est
// pas encore abonnée. Les entrepreneurs individuels sont écartés : leur nom est celui d'une personne.

class SecteurQuiEmbauche {
  const SecteurQuiEmbauche(this.codeNaf, this.libelle);

  final String codeNaf;
  final String libelle;
}

class EntrepriseDuMetier {
  const EntrepriseDuMetier({
    required this.nom,
    required this.secteur,
    required this.adresse,
    required this.employeur,
    this.trancheEffectif,
    this.distanceKm,
  });

  final String nom;
  final String secteur;
  final String adresse;
  final bool employeur;
  final String? trancheEffectif;
  final double? distanceKm;

  factory EntrepriseDuMetier.depuisDemo(dynamic json) {
    return EntrepriseDuMetier(
      nom: json['nom'] as String,
      secteur: json['secteur'] as String,
      adresse: json['adresse'] as String,
      employeur: json['employeur'] == true,
      trancheEffectif: json['trancheEffectif'] as String?,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    );
  }
}

// Tranches d'effectif salarié de l'Insee, dites simplement.
String? effectifLisible(String? tranche) => switch (tranche) {
  '00' => 'Pas de salarié',
  '01' => '1 ou 2 salariés',
  '02' => '3 à 5 salariés',
  '03' => '6 à 9 salariés',
  '11' => '10 à 19 salariés',
  '12' => '20 à 49 salariés',
  '21' => '50 à 99 salariés',
  '22' => '100 à 199 salariés',
  '31' => '200 à 249 salariés',
  '32' => '250 à 499 salariés',
  '41' => '500 à 999 salariés',
  '42' => '1 000 à 1 999 salariés',
  '51' => '2 000 à 4 999 salariés',
  '52' => '5 000 à 9 999 salariés',
  '53' => 'Plus de 10 000 salariés',
  _ => null,
};

class EntreprisesClient {
  EntreprisesClient._();

  static final instance = EntreprisesClient._();

  static const _annuaire = 'https://recherche-entreprises.api.gouv.fr/near_point';
  static const rayonKm = 10;

  final _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 30)));
  Map<String, dynamic>? _secteurs;

  Future<List<SecteurQuiEmbauche>> secteurs(String codeRome) async {
    if (_secteurs == null) {
      final octets = await rootBundle.load('assets/poc_orientation_secteurs.json');
      _secteurs = jsonDecode(utf8.decode(octets.buffer.asUint8List(octets.offsetInBytes, octets.lengthInBytes)))
          as Map<String, dynamic>;
    }
    return [
      for (final secteur in (_secteurs![codeRome] as List? ?? const []))
        if (secteur case [final String naf, final String libelle]) SecteurQuiEmbauche(naf, libelle),
    ];
  }

  // Le secteur qui embauche le plus d'abord (6 établissements au plus), puis les autres ; les employeurs, puis les plus
  // proches.
  Future<List<EntrepriseDuMetier>> entreprises(
    String codeRome, {
    double? latitude,
    double? longitude,
    required bool modeDemo,
  }) async {
    if (modeDemo) {
      final json = jsonDecode(await rootBundle.loadDemoAsset('poc_orientation_entreprises'));
      return [for (final entreprise in (json['metiers'][codeRome] as List? ?? const [])) EntrepriseDuMetier.depuisDemo(entreprise)];
    }
    if (latitude == null || longitude == null) return [];
    final parRang = <List<EntrepriseDuMetier>>[];
    final vus = <String>{};
    for (final secteur in await secteurs(codeRome)) {
      final reponse = await _dio.get<Map<String, dynamic>>(
        _annuaire,
        queryParameters: {
          'lat': latitude,
          'long': longitude,
          'radius': rayonKm,
          'activite_principale': secteur.codeNaf,
          'per_page': 25,
        },
      );
      final trouvees = <EntrepriseDuMetier>[];
      for (final entreprise in reponse.data!['results'] as List<dynamic>) {
        if (entreprise['nature_juridique'] == '1000') continue;
        for (final etablissement in (entreprise['matching_etablissements'] as List<dynamic>? ?? const [])) {
          if (etablissement['activite_principale'] != secteur.codeNaf || etablissement['etat_administratif'] != 'A') {
            continue;
          }
          final lat = double.tryParse('${etablissement['latitude']}');
          final lon = double.tryParse('${etablissement['longitude']}');
          if (lat == null || lon == null || !vus.add('${etablissement['siret']}')) continue;
          final enseignes = etablissement['liste_enseignes'] as List<dynamic>?;
          trouvees.add(
            EntrepriseDuMetier(
              nom: (enseignes?.isNotEmpty ?? false)
                  ? enseignes!.first as String
                  : entreprise['nom_raison_sociale'] as String? ?? entreprise['nom_complet'] as String? ?? '',
              secteur: secteur.libelle,
              adresse: etablissement['adresse'] as String? ?? '',
              employeur: etablissement['caractere_employeur'] == 'O',
              trancheEffectif: etablissement['tranche_effectif_salarie'] as String?,
              distanceKm: distanceKm(latitude, longitude, lat, lon),
            ),
          );
        }
      }
      trouvees.sort(
        (a, b) => a.employeur != b.employeur ? (a.employeur ? -1 : 1) : (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0),
      );
      parRang.add(trouvees);
    }
    if (parRang.isEmpty) return [];
    final premier = parRang.first.take(6).toList();
    final autres = parRang.skip(1).expand((liste) => liste).toList()
      ..sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
    return [...premier, ...autres.take(10 - premier.length)];
  }
}
