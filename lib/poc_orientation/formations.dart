import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:pass_emploi_app/utils/asset_bundle_extensions.dart';

// « Se former » dans l'app, sans lien vers d'autres sites : les diplômes du métier (Onisep), les formations en
// alternance près de chez le jeune (catalogue de l'apprentissage, celui de La bonne alternance) et les formations
// continues (Mon Compte Formation). Sources ouvertes, sans clé ; en démo, fichiers relevés autour de Lille.

class DiplomeOnisep {
  const DiplomeOnisep({
    required this.id,
    required this.libelle,
    required this.type,
    required this.duree,
    required this.niveauSortie,
  });

  final String id;
  final String libelle;
  final String type;
  final String duree;
  final String niveauSortie;

  String get lien => 'https://www.onisep.fr/http/redirection/formation/slug/$id';
}

class FormationAlternance {
  const FormationAlternance({
    required this.intitule,
    required this.etablissement,
    required this.ville,
    this.dureeAnnees,
    this.courriel,
    this.lien,
    this.distanceKm,
  });

  final String intitule;
  final String etablissement;
  final String ville;
  final String? dureeAnnees;
  final String? courriel;
  final String? lien;
  final double? distanceKm;

  factory FormationAlternance.depuisDemo(dynamic json) {
    return FormationAlternance(
      intitule: json['intitule'] as String,
      etablissement: json['etablissement'] as String,
      ville: json['ville'] as String,
      dureeAnnees: json['duree']?.toString(),
      courriel: json['courriel'] as String?,
      lien: json['lienOnisep'] as String?,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    );
  }
}

class FormationContinue {
  const FormationContinue({
    required this.intitule,
    required this.organisme,
    this.niveau,
    this.heures,
    this.coutEuros,
    this.sessions,
    this.aDistance = false,
  });

  final String intitule;
  final String organisme;
  final String? niveau;
  final int? heures;
  final int? coutEuros;
  final int? sessions;
  final bool aDistance;

  factory FormationContinue.depuisDemo(dynamic json) {
    return FormationContinue(
      intitule: json['intitule'] as String,
      organisme: json['organisme'] as String,
      niveau: json['niveau'] as String?,
      heures: json['heures'] as int?,
      coutEuros: json['coutEuros'] as int?,
      sessions: json['sessions'] as int?,
      aDistance: json['aDistance'] == true,
    );
  }

  factory FormationContinue.depuisMonCompteFormation(dynamic json) {
    final heures = json['nombre_heures_total_mean'] as num?;
    final cout = json['frais_ttc_tot_mean'] as num?;
    return FormationContinue(
      intitule: json['intitule_formation'] as String? ?? '',
      organisme: json['nom_of'] as String? ?? '',
      niveau: json['libelle_niveau_sortie_formation'] as String?,
      heures: heures?.round(),
      coutEuros: cout?.round(),
      sessions: (json['nb_session_active'] as num?)?.toInt(),
      aDistance: ((json['nb_session_a_distance'] as num?) ?? 0) > 0,
    );
  }
}

double distanceKm(double latitude1, double longitude1, double latitude2, double longitude2) {
  double radians(double degres) => degres * pi / 180;
  final h = pow(sin(radians(latitude2 - latitude1) / 2), 2) +
      cos(radians(latitude1)) * cos(radians(latitude2)) * pow(sin(radians(longitude2 - longitude1) / 2), 2);
  return 6371 * 2 * asin(sqrt(h));
}

// Le catalogue écrit les intitulés en majuscules : « BOULANGER (CAP) » devient « Boulanger (CAP) ». Ce qui est entre
// parenthèses (le diplôme) garde ses majuscules.
String intituleLisible(String intitule) {
  if (intitule != intitule.toUpperCase()) return intitule;
  final morceaux = intitule.split(RegExp(r'(?=\()|(?<=\))'));
  final texte = morceaux.map((morceau) => morceau.startsWith('(') ? morceau : morceau.toLowerCase()).join();
  return texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);
}

// Fichiers de plus de 50 Ko : lus sans passer par un isolate (rootBundle.loadString le ferait), puis gardés en mémoire.
Future<dynamic> _lireAsset(String chemin) async {
  final octets = await rootBundle.load(chemin);
  return jsonDecode(utf8.decode(octets.buffer.asUint8List(octets.offsetInBytes, octets.lengthInBytes)));
}

class FormationsClient {
  FormationsClient._();

  static final instance = FormationsClient._();

  static const _catalogueApprentissage = 'https://catalogue-apprentissage.intercariforef.org/api/v1/entity/formations';
  static const _monCompteFormation =
      'https://opendata.caissedesdepots.fr/api/explore/v2.1/catalog/datasets/moncompteformation_catalogueformation/records';

  final _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 30)));
  Map<String, dynamic>? _diplomes;

  // Les diplômes Onisep de tous les métiers sont dans l'app (fichier généré depuis l'open data) : rien à appeler.
  Future<List<DiplomeOnisep>> diplomes(String codeRome) async {
    final json = _diplomes ??= await _lireAsset('assets/poc_orientation_diplomes.json') as Map<String, dynamic>;
    final formations = json['formations'] as Map<String, dynamic>;
    return [
      for (final id in (json['metiers'][codeRome] as List? ?? const []))
        if (formations[id] case [final String libelle, final String type, final String duree, final String niveau])
          DiplomeOnisep(id: id as String, libelle: libelle, type: type, duree: duree, niveauSortie: niveau),
    ];
  }

  Future<List<FormationAlternance>> alternance(
    String codeRome, {
    required String? departement,
    double? latitude,
    double? longitude,
    required bool modeDemo,
  }) async {
    if (modeDemo) {
      final json = jsonDecode(await rootBundle.loadDemoAsset('poc_orientation_alternance'));
      return [for (final formation in (json['metiers'][codeRome] as List? ?? const [])) FormationAlternance.depuisDemo(formation)];
    }
    if (departement == null) return [];
    final query = jsonEncode({'rome_codes': codeRome, 'num_departement': departement, 'catalogue_published': true});
    final reponse = await _dio.get<Map<String, dynamic>>(
      _catalogueApprentissage,
      queryParameters: {'query': query, 'limit': 100},
    );
    final vues = <String>{};
    final formations = <FormationAlternance>[];
    for (final json in reponse.data!['formations'] as List<dynamic>) {
      final etablissement =
          (json['etablissement_formateur_enseigne'] as String?)?.trim().isNotEmpty == true
              ? json['etablissement_formateur_enseigne'] as String
              : json['etablissement_formateur_entreprise_raison_sociale'] as String? ?? '';
      final intitule = json['intitule_long'] as String? ?? '';
      if (!vues.add('$intitule|$etablissement')) continue;
      final coordonnees = (json['lieu_formation_geo_coordonnees'] as String? ?? '').split(',').map(double.tryParse).toList();
      final distance = latitude != null && longitude != null && coordonnees.length == 2 && !coordonnees.contains(null)
          ? distanceKm(latitude, longitude, coordonnees[0]!, coordonnees[1]!)
          : null;
      formations.add(
        FormationAlternance(
          intitule: intitule,
          etablissement: etablissement,
          ville: json['localite'] as String? ?? '',
          dureeAnnees: json['duree']?.toString(),
          courriel: json['etablissement_formateur_courriel'] as String?,
          lien: json['onisep_url'] as String?,
          distanceKm: distance,
        ),
      );
    }
    formations.sort((a, b) => (a.distanceKm ?? double.infinity).compareTo(b.distanceKm ?? double.infinity));
    return formations;
  }

  Future<List<FormationContinue>> continues(String codeRome, {required String? departement, required bool modeDemo}) async {
    if (modeDemo) {
      final json = jsonDecode(await rootBundle.loadDemoAsset('poc_orientation_formations_continues'));
      return [for (final formation in (json['metiers'][codeRome] as List? ?? const [])) FormationContinue.depuisDemo(formation)];
    }
    if (departement == null) return [];
    final filtreRome = [for (var i = 1; i <= 5; i++) 'code_rome_$i="$codeRome"'].join(' or ');
    final reponse = await _dio.get<Map<String, dynamic>>(
      _monCompteFormation,
      queryParameters: {
        'where': '($filtreRome) and code_departement="$departement" and nb_session_active>0',
        'order_by': 'nb_session_active desc',
        'limit': 20,
      },
    );
    return [for (final json in reponse.data!['results'] as List<dynamic>) FormationContinue.depuisMonCompteFormation(json)];
  }
}
