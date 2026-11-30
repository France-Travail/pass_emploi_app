import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pass_emploi_app/poc_evenements/filtres_poc_evenements.dart';
import 'package:pass_emploi_app/utils/asset_bundle_extensions.dart';

// Mode démo du POC « événements » : une quarantaine d'événements simulés autour de Lille et en ligne
// (assets/mode_demo/poc_evenements_emploi.json), avec les champs que l'API Mes évènements emploi de France Travail
// renvoie déjà. Les dates sont relatives au jour de la démo. Les filtres s'appliquent vraiment ; la ville saisie
// reste ignorée, comme dans le reste de la démo : les distances sont comptées depuis Lille, la ville de la démo.

const _fichierDemo = 'poc_evenements_emploi';
const _limiteParDefaut = 20;

const _typesParCode = {
  '13': "Réunion d'information",
  '14': 'Forum',
  '15': 'Conférence',
  '16': 'Atelier',
  '17': 'Salon en ligne',
  '18': 'Job dating',
  '31': "Visites d'entreprise",
  '32': 'Portes ouvertes',
};

// Règle de l'API France Travail : un événement multisectoriel remonte pour tout secteur s'il a l'un de ces objectifs.
const _objectifsMultisecteur = {
  'Recrutement',
  'Recrutement sans CV',
  'Découverte formation',
  'Découverte secteur / métier',
};

const _enPhysique = 'en physique';
const _aDistance = 'à distance';

final _formatApi = DateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'");

class PocEvenementDemo {
  final Map<String, dynamic> _json;
  final DateTime debut;
  final DateTime fin;
  final List<Map<String, dynamic>> _sessions;

  PocEvenementDemo._(this._json, this.debut, this.fin, this._sessions);

  factory PocEvenementDemo.fromJson(Map<String, dynamic> json, DateTime maintenant) {
    final jour = (json['jour'] as num).toInt();
    final sessions = ((json['sessions'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (session) => {
            'dateTimeDebut': _dateApi(
              maintenant,
              (session['jour'] as num?)?.toInt() ?? jour,
              session['debut'] as String,
            ),
            'dateTimeFin': _dateApi(maintenant, (session['jour'] as num?)?.toInt() ?? jour, session['fin'] as String),
            if (session['placesRestantes'] != null) 'placesRestantes': session['placesRestantes'],
          },
        )
        .toList();
    return PocEvenementDemo._(
      json,
      _date(maintenant, jour, json['debut'] as String),
      _date(maintenant, jour, json['fin'] as String),
      sessions,
    );
  }

  String get id => _json['id'] as String;

  String get type => _json['typeEvenement'] as String;

  int get distanceKm => (_json['distanceKm'] as num?)?.toInt() ?? 0;

  List<String> get modalites => _textes('modalites');

  List<String> get publics => _textes('publics');

  List<String> get objectifs => _textes('objectifs');

  bool get enPhysique => modalites.contains(_enPhysique);

  bool get aDistance => modalites.contains(_aDistance);

  bool correspondAuSecteur(String lettre) {
    if (_textes('secteurs').contains(lettre)) return true;
    final multisectoriel = _json['multisectoriel'] == true;
    return multisectoriel && objectifs.any(_objectifsMultisecteur.contains);
  }

  /// Champs de la liste, comme notre API les renvoie (plus `publics`, `operations` et les places du POC).
  Map<String, dynamic> liste() {
    return {
      'id': id,
      'titre': _json['titre'],
      'typeEvenement': type,
      'ville': _json['ville'],
      'codePostal': _json['codePostal'],
      'dateTimeDebut': _formatApi.format(debut.toUtc()),
      'dateTimeFin': _formatApi.format(fin.toUtc()),
      'modalites': modalites,
      'publics': publics,
      'operations': _textes('operations'),
      ..._places(),
    };
  }

  /// Champs de la fiche, comme notre API les renvoie, plus ceux que le POC propose de transmettre.
  Map<String, dynamic> detail() {
    return {
      ...liste(),
      'description': _json['description'],
      'deroulement': _json['deroulement'],
      'latitude': _json['latitude'],
      'longitude': _json['longitude'],
      'url': _json['url'],
      'objectifs': objectifs,
      'benefices': _textes('benefices'),
      'organisateur': _json['organisateur'],
      'etablissement': _json['etablissement'],
      'intervenants': _json['intervenants'] ?? const [],
      'offres': _json['offres'] ?? const [],
      'sessions': _sessions,
    };
  }

  Map<String, dynamic> _places() {
    return {
      'nombrePlacesTotalPresentiel': _json['placesPresentiel'] ?? 0,
      'nombreInscritsPresentiel': _json['inscritsPresentiel'] ?? 0,
      'nombrePlacesTotalDistancel': _json['placesDistance'] ?? 0,
      'nombreInscritsDistancel': _json['inscritsDistance'] ?? 0,
    };
  }

  List<String> _textes(String cle) => ((_json[cle] as List?) ?? const []).cast<String>();
}

DateTime _date(DateTime maintenant, int jour, String heure) {
  final [heures, minutes] = heure.split(':').map(int.parse).toList();
  return DateTime(maintenant.year, maintenant.month, maintenant.day + jour, heures, minutes);
}

String _dateApi(DateTime maintenant, int jour, String heure) =>
    _formatApi.format(_date(maintenant, jour, heure).toUtc());

/// Réponse simulée pour la liste (GET /evenements-emploi) ou la fiche (GET /evenements-emploi/:id) ; null sinon.
Future<Response<dynamic>?> pocEvenementsEmploiDemoResponse(RequestOptions options) async {
  if (options.method != 'GET') return null;
  final segments = options.uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
  if (segments.isEmpty) return null;

  if (segments.last == 'evenements-emploi') {
    final evenements = await chargerEvenementsDemo();
    return Response(
      requestOptions: options,
      statusCode: 200,
      data: rechercherEvenementsDemo(evenements, options.queryParameters),
    );
  }

  if (segments.length >= 2 && segments[segments.length - 2] == 'evenements-emploi') {
    final evenements = await chargerEvenementsDemo();
    final evenement = evenements.where((evenement) => evenement.id == segments.last).firstOrNull;
    if (evenement == null) return null;
    return Response(requestOptions: options, statusCode: 200, data: evenement.detail());
  }

  if (segments.length >= 2 && segments[segments.length - 2] == 'offres-emploi') {
    final offre = await _offreLiee(segments.last);
    if (offre == null) return null;
    return Response(requestOptions: options, statusCode: 200, data: offre);
  }
  return null;
}

const _urlOffresFranceTravail = 'https://candidat.francetravail.fr/offres/recherche';

/// Offres liées au job dating de la démo, à Lille : la fiche d'offre de la démo, avec leurs informations.
Future<Map<String, dynamic>?> _offreLiee(String id) async {
  final json = jsonDecode(await rootBundle.loadDemoAsset(_fichierDemo)) as Map<String, dynamic>;
  final offre = ((json['offresLiees'] as List?) ?? const [])
      .cast<Map<String, dynamic>>()
      .where((offre) => offre['id'] == id)
      .firstOrNull;
  if (offre == null) return null;

  final base = jsonDecode(await rootBundle.loadDemoAsset('offre_emploi_detail')) as Map<String, dynamic>;
  final baseData = base['data'] as Map<String, dynamic>;
  final data = Map<String, dynamic>.of(baseData)
    ..remove('contact')
    ..remove('agence')
    ..addAll({
      'id': id,
      'intitule': offre['intitule'],
      'appellationlibelle': offre['intitule'],
      'description': offre['description'],
      'dateCreation': _formatApi.format(DateTime.now().subtract(const Duration(days: 2)).toUtc()),
      'lieuTravail': {
        'libelle': offre['lieu'],
        'latitude': offre['latitude'],
        'longitude': offre['longitude'],
        'codePostal': offre['codePostal'],
      },
      'entreprise': {...(baseData['entreprise'] as Map<String, dynamic>), 'nom': offre['entreprise']},
      'typeContrat': offre['typeContrat'],
      'typeContratLibelle': offre['typeContratLibelle'],
      'dureeTravailLibelleConverti': offre['duree'],
      'dureeTravailLibelle': offre['horaires'] ?? baseData['dureeTravailLibelle'],
      'salaire': offre['salaire'] != null ? {'libelle': offre['salaire']} : baseData['salaire'],
      'nombrePostes': offre['nombrePostes'],
      'experienceExige': 'D',
      'experienceLibelle': 'Débutant accepté',
      'origineOffre': {'origine': '1', 'urlOrigine': _urlOffresFranceTravail},
    });
  return {
    'id': id,
    'urlRedirectPourPostulation': _urlOffresFranceTravail,
    'origine': {'nom': 'France Travail'},
    'data': data,
  };
}

Future<List<PocEvenementDemo>> chargerEvenementsDemo({DateTime? maintenant}) async {
  final json = jsonDecode(await rootBundle.loadDemoAsset(_fichierDemo)) as Map<String, dynamic>;
  final now = maintenant ?? DateTime.now();
  return (json['evenements'] as List)
      .map((evenement) => PocEvenementDemo.fromJson(evenement as Map<String, dynamic>, now))
      .toList();
}

/// Filtre, trie par date et pagine les événements de démo comme le ferait l'API, à partir des paramètres de l'app.
/// `perimetre=france` : événements à distance de toute la France ; sinon, événements en présentiel dans le rayon.
Map<String, dynamic> rechercherEvenementsDemo(List<PocEvenementDemo> evenements, Map<String, dynamic> parametres) {
  final aDistancePartout = parametres['perimetre']?.toString() == 'france';
  final rayon = int.tryParse(parametres['rayon']?.toString() ?? '') ?? rayonParDefautKm;
  final type = _typesParCode[parametres['typeEvenement']?.toString()];
  final secteur = parametres['secteurActivite']?.toString();
  final modalite = parametres['modalite']?.toString();
  final publics = _codes(parametres['publics'])
      .map(PublicEvenement.fromCode)
      .nonNulls
      .map((p) => p.libelleFranceTravail);
  final objectifs = _codes(parametres['objectifs'])
      .map(ObjectifEvenement.fromCode)
      .nonNulls
      .map((o) => o.libelleFranceTravail);
  final dateDebut = DateTime.tryParse(parametres['dateDebut']?.toString() ?? '');
  final dateFin = DateTime.tryParse(parametres['dateFin']?.toString() ?? '');

  final retenus = evenements.where((evenement) {
    if (aDistancePartout && !evenement.aDistance) return false;
    if (!aDistancePartout && (!evenement.enPhysique || evenement.distanceKm > rayon)) return false;
    if (modalite == 'ADIST' && !evenement.aDistance) return false;
    if (modalite == 'ENPHY' && !evenement.enPhysique) return false;
    if (type != null && evenement.type.toLowerCase() != type.toLowerCase()) return false;
    if (secteur != null && !evenement.correspondAuSecteur(secteur)) return false;
    if (publics.isNotEmpty && !evenement.publics.any(publics.contains)) return false;
    if (objectifs.isNotEmpty && !evenement.objectifs.any(objectifs.contains)) return false;
    if (dateDebut != null && evenement.debut.isBefore(dateDebut)) return false;
    if (dateFin != null && evenement.debut.isAfter(dateFin)) return false;
    return true;
  }).toList()..sort((a, b) => a.debut.compareTo(b.debut));

  final page = int.tryParse(parametres['page']?.toString() ?? '') ?? 1;
  final limite = int.tryParse(parametres['limit']?.toString() ?? '') ?? _limiteParDefaut;
  final debut = ((page - 1) * limite).clamp(0, retenus.length);
  final fin = (debut + limite).clamp(0, retenus.length);
  return {
    'pagination': {'page': page, 'limit': limite, 'total': retenus.length},
    'results': retenus.sublist(debut, fin).map((evenement) => evenement.liste()).toList(),
  };
}

List<String> _codes(dynamic valeur) {
  if (valeur == null) return const [];
  if (valeur is List) return valeur.map((element) => element.toString()).toList();
  return valeur.toString().split(',').where((code) => code.trim().isNotEmpty).toList();
}
