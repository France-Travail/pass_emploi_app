import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:pass_emploi_app/poc_offres_emploi/filtres_poc_offres_emploi.dart';
import 'package:pass_emploi_app/utils/asset_bundle_extensions.dart';

// Mode démo du POC « offres d'emploi » : 50 offres simulées (assets/mode_demo/poc_offres_emploi.json), avec les
// champs que l'API Offres d'emploi de France Travail renvoie déjà. Les filtres et le tri s'appliquent vraiment ;
// le mot-clé et le lieu restent ignorés, comme dans le reste de la démo.
// Lumo (12/12/2026) : l'alternance a ses propres offres simulées (assets/mode_demo/poc_offres_alternance.json),
// 8 alternances en logistique autour de Lille. « Voir les offres » d'une carte de Lumo montre ainsi des offres qui
// vont avec ce qu'il vient de dire. Aucune n'existe : l'entreprise s'appelle « Entreprise de démonstration ».

const _fichierDemo = 'poc_offres_emploi';
const _fichierDemoAlternance = 'poc_offres_alternance';
const _limiteParDefaut = 50;

// Mêmes regroupements que notre API (toPoleEmploiContrat).
const _codesParContrat = {
  'CDI': {'CDI', 'DIN'},
  'CDD-interim-saisonnier': {'CDD', 'MIS', 'SAI', 'DDI'},
  'autre': {'CCE', 'FRA', 'LIB', 'REP', 'TTI'},
};
const _dureeParCode = {'1': 'Temps plein', '2': 'Temps partiel'};

class PocOffreDemo {
  final String id;
  final Map<String, dynamic> liste;
  final Map<String, dynamic> detail;
  final int distanceKm;
  final int rangPertinence;
  final bool sansDiplomeNiExperience;

  PocOffreDemo({
    required this.id,
    required this.liste,
    required this.detail,
    required this.distanceKm,
    required this.rangPertinence,
    required this.sansDiplomeNiExperience,
  });

  factory PocOffreDemo.fromJson(Map<String, dynamic> json) {
    final liste = json['liste'] as Map<String, dynamic>;
    final demo = json['demo'] as Map<String, dynamic>;
    return PocOffreDemo(
      id: liste['id'] as String,
      liste: liste,
      detail: json['detail'] as Map<String, dynamic>,
      distanceKm: (demo['distanceKm'] as num).toInt(),
      rangPertinence: (demo['rangPertinence'] as num).toInt(),
      sansDiplomeNiExperience: demo['sansDiplomeNiExperience'] as bool,
    );
  }

  DateTime get datePublication => DateTime.parse(liste['dateCreation'] as String);
}

/// Réponse simulée pour la liste (GET /offres-emploi) ou la fiche (GET /offres-emploi/:id) ; null sinon.
Future<Response<dynamic>?> pocOffresEmploiDemoResponse(RequestOptions options) async {
  if (options.method != 'GET') return null;
  final segments = options.uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
  if (segments.contains('favoris') || segments.isEmpty) return null;

  if (segments.last == 'offres-emploi') {
    final alternance = options.queryParameters['alternance']?.toString() == 'true';
    final offres = await chargerOffresDemo(alternance: alternance);
    return Response(requestOptions: options, data: rechercherOffresDemo(offres, options.queryParameters), statusCode: 200);
  }

  if (segments.length >= 2 && segments[segments.length - 2] == 'offres-emploi') {
    final offres = [...await chargerOffresDemo(), ...await chargerOffresDemo(alternance: true)];
    final offre = offres.where((offre) => offre.id == segments.last).firstOrNull;
    if (offre == null) return null;
    final base = jsonDecode(await rootBundle.loadDemoAsset('offre_emploi_detail')) as Map<String, dynamic>;
    final data = Map<String, dynamic>.of(base['data'] as Map<String, dynamic>)
      ..remove('contact')
      ..remove('agence')
      ..addAll(offre.detail);
    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'id': offre.id,
        'urlRedirectPourPostulation': (offre.detail['origineOffre'] as Map<String, dynamic>)['urlOrigine'],
        'origine': offre.liste['origine'],
        'data': data,
      },
    );
  }
  return null;
}

Future<List<PocOffreDemo>> chargerOffresDemo({DateTime? maintenant, bool alternance = false}) async {
  final fichier = alternance ? _fichierDemoAlternance : _fichierDemo;
  final texte = remplacerDatesRelatives(await rootBundle.loadDemoAsset(fichier), maintenant ?? DateTime.now());
  final json = jsonDecode(texte) as Map<String, dynamic>;
  return (json['offres'] as List).map((offre) => PocOffreDemo.fromJson(offre as Map<String, dynamic>)).toList();
}

/// `<NOW_LESS_N>` → date UTC d'il y a N jours, au format de l'API.
String remplacerDatesRelatives(String texte, DateTime maintenant) {
  return texte.replaceAllMapped(RegExp(r'<NOW_LESS_(\d+)>'), (match) {
    final jours = int.parse(match[1]!);
    return maintenant.subtract(Duration(days: jours)).toUtc().toIso8601String();
  });
}

/// Filtre, trie et pagine les offres de démo comme le ferait l'API, à partir des paramètres envoyés par l'app.
Map<String, dynamic> rechercherOffresDemo(
  List<PocOffreDemo> offres,
  Map<String, dynamic> parametres, {
  DateTime? maintenant,
}) {
  final now = maintenant ?? DateTime.now();
  final contrats = _valeurs(parametres['contrat']).expand((contrat) => _codesParContrat[contrat] ?? <String>{}).toSet();
  final durees = _valeurs(parametres['duree']).map((duree) => _dureeParCode[duree]).whereType<String>().toSet();
  final rayon = int.tryParse(parametres['rayon']?.toString() ?? '');
  final publieeDepuis = int.tryParse(parametres['publieeDepuis']?.toString() ?? '');
  final debutant = parametres['debutantAccepte']?.toString() == 'true';
  final sansDiplome = parametres['sansDiplomeNiExperience']?.toString() == 'true';
  final tri = TriOffres.fromName(parametres['tri']?.toString()) ?? TriOffres.recentes;

  final retenues = offres.where((offre) {
    if (debutant && offre.liste['debutantAccepte'] != true) return false;
    if (sansDiplome && !offre.sansDiplomeNiExperience) return false;
    if (contrats.isNotEmpty && !contrats.contains(offre.liste['typeContrat'])) return false;
    if (durees.isNotEmpty && !durees.contains(offre.liste['duree'])) return false;
    if (rayon != null && parametres['commune'] != null && offre.distanceKm > rayon) return false;
    if (publieeDepuis != null && now.difference(offre.datePublication).inHours > publieeDepuis * 24) return false;
    return true;
  }).toList();

  int plusRecenteDAbord(PocOffreDemo a, PocOffreDemo b) => b.datePublication.compareTo(a.datePublication);
  retenues.sort(switch (tri) {
    TriOffres.recentes => plusRecenteDAbord,
    TriOffres.pertinentes => (a, b) => a.rangPertinence.compareTo(b.rangPertinence),
    TriOffres.proches => (a, b) {
        final distance = a.distanceKm.compareTo(b.distanceKm);
        return distance != 0 ? distance : plusRecenteDAbord(a, b);
      },
  });

  final page = int.tryParse(parametres['page']?.toString() ?? '') ?? 1;
  final limite = int.tryParse(parametres['limit']?.toString() ?? '') ?? _limiteParDefaut;
  final debut = ((page - 1) * limite).clamp(0, retenues.length);
  final fin = (debut + limite).clamp(0, retenues.length);
  return {
    'pagination': {'page': page, 'limit': limite, 'total': retenues.length},
    'results': retenues.sublist(debut, fin).map((offre) => offre.liste).toList(),
  };
}

List<String> _valeurs(dynamic valeur) {
  if (valeur == null) return const [];
  if (valeur is List) return valeur.map((element) => element.toString()).toList();
  return valeur.toString().split(',');
}
