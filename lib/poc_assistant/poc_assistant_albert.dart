import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/utils/log.dart';

// POC « assistant IA », essai « Albert » (07/12/2026). Au lieu de lire ses réponses écrites à l'avance, l'assistant
// envoie le message du jeune à un petit serveur qui tourne sur le PC. Ce serveur garde la clé d'Albert, choisit les
// lignes du référentiel, fait rédiger la réponse par Albert et la vérifie. L'app ne connaît ni la clé ni Albert.
//
// Le même serveur donne un avis sur un CV envoyé en photo, et fait passer un entretien d'entraînement, à l'écrit.
//
// L'essai n'existe que dans une version compilée exprès, avec l'adresse du serveur :
//   --dart-define=POC_ASSISTANT_ALBERT_URL=http://127.0.0.1:4180
// Sans cette option (toutes les versions distribuées), rien ici ne sert : l'assistant reste celui de la démo et rien
// ne part sur le réseau.

/// Adresse du serveur local, fixée à la compilation. Vide = pas d'essai.
const pocAssistantAlbertAdresse = String.fromEnvironment('POC_ASSISTANT_ALBERT_URL');

/// L'essai ne parle qu'à un serveur qui tourne sur l'appareil lui-même (le PC, relié à l'émulateur par
/// « adb reverse ») : toute autre adresse est refusée, et l'assistant reste alors celui de la démo.
Uri? pocAssistantAlbertUri(String adresse) {
  final uri = Uri.tryParse(adresse.trim());
  if (uri == null || uri.scheme != 'http' || uri.userInfo.isNotEmpty) return null;
  if (uri.host != '127.0.0.1' && uri.host != 'localhost') return null;
  return uri;
}

/// Le serveur de l'essai, s'il y en a un dans cette version de l'app.
PocAssistantAlbertClient? pocAssistantAlbertParDefaut() {
  final uri = pocAssistantAlbertUri(pocAssistantAlbertAdresse);
  return uri == null ? null : PocAssistantAlbertHttp(uri);
}

/// Ce que le serveur dit de la demande. Le message de sécurité, lui, reste fixe dans l'app.
enum PocAssistantAlbertCategorie {
  services('services'),
  recherche('recherche'),
  cvEntretien('cv_entretien'),
  precision('precision'),
  rienTrouve('rien_trouve'),
  horsSujet('hors_sujet'),
  salutation('salutation'),
  detresse('detresse');

  const PocAssistantAlbertCategorie(this.code);

  final String code;

  static PocAssistantAlbertCategorie? depuis(Object? code) {
    for (final categorie in values) {
      if (categorie.code == code) return categorie;
    }
    return null;
  }
}

/// Une ligne du référentiel proposée par le serveur. Le libellé, le lien et le service viennent de nos données,
/// jamais du texte rédigé par Albert.
class PocAssistantAlbertCarte {
  const PocAssistantAlbertCarte({
    required this.id,
    required this.libelle,
    required this.type,
    required this.theme,
    required this.titreObjectif,
    this.url,
    this.nomService,
    this.ecran,
  });

  static final _identifiant = RegExp(r'^[A-Za-z0-9_-]{1,40}$');
  static final _themeAttendu = RegExp(r'^[A-Z_]{2,40}$');

  /// null si la carte n'a pas la forme attendue : elle n'est alors pas montrée.
  static PocAssistantAlbertCarte? depuisJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = _texte(json['id'], 40);
    final libelle = _texte(json['libelle'], 200);
    if (id == null || libelle == null || !_identifiant.hasMatch(id)) return null;
    final url = _lien(json['url']);
    final ecranApp = json['ecranApp'];
    final ecran = url != null ? null : ActionPlanScreen.fromApi(ecranApp is String ? ecranApp : null);
    final theme = _texte(json['theme'], 40);
    return PocAssistantAlbertCarte(
      id: id,
      libelle: libelle,
      // Le type se déduit de ce que la carte contient vraiment : un lien sans adresse ne peut pas s'afficher.
      type: url != null
          ? ActionPlanActionKind.link
          : ecran != null
          ? ActionPlanActionKind.app
          : ActionPlanActionKind.advice,
      url: url,
      nomService: _texte(json['nomService'], 80),
      ecran: ecran,
      theme: theme != null && _themeAttendu.hasMatch(theme) ? theme : 'VIE_QUOTIDIENNE',
      titreObjectif: _texte(json['titreObjectif'], 80) ?? 'Mes démarches',
    );
  }

  /// Identifiant de la ligne dans le référentiel (« p-262 »).
  final String id;
  final String libelle;
  final ActionPlanActionKind type;
  final String? url;
  final String? nomService;
  final ActionPlanScreen? ecran;

  /// Thème de l'objectif où ranger l'action si le jeune l'ajoute à son plan, et titre de cet objectif.
  final String theme;
  final String titreObjectif;
}

class PocAssistantAlbertReponse {
  const PocAssistantAlbertReponse({
    required this.categorie,
    required this.texte,
    this.cartes = const [],
    this.recherche,
    this.points = const [],
    this.sources = const [],
    this.suites = const [],
  });

  static const _cartesAuPlus = 3;
  static const _pointsAuPlus = 2;
  static const _sourcesAuPlus = 4;
  static const _suitesAuPlus = 3;
  static const _sourceRecherche = 'recherche';

  /// Lève [PocAssistantAlbertErreur] si la réponse n'a pas la forme attendue.
  factory PocAssistantAlbertReponse.depuisJson(Map<String, dynamic> json) {
    final categorie = PocAssistantAlbertCategorie.depuis(json['categorie']);
    final texte = _redige(json['reponse'], 1200);
    final cartes = json['cartes'];
    if (categorie == null || texte == null || (cartes != null && cartes is! List<dynamic>)) {
      throw const PocAssistantAlbertErreur('reponse_illisible');
    }
    return PocAssistantAlbertReponse(
      categorie: categorie,
      texte: texte,
      cartes: _cartes(cartes, _cartesAuPlus),
      recherche: _recherche(json['recherche']),
      // Lumo (11/12/2026). Un serveur plus ancien ne les envoie pas : la réponse s'affiche alors sans eux.
      points: _textes(json['points'], _pointsAuPlus, 110),
      sources: _sources(json['sources']),
      suites: _textes(json['suites'], _suitesAuPlus, 45),
    );
  }

  final PocAssistantAlbertCategorie categorie;

  /// Le texte rédigé par Albert, déjà vérifié par le serveur.
  final String texte;
  final List<PocAssistantAlbertCarte> cartes;
  final PocAssistantRechercheComprise? recherche;

  /// Les « points clés » rédigés par Albert, vérifiés un par un par le serveur. Deux au plus.
  final List<String> points;

  /// Ce qui a servi à répondre : le nom des lignes du référentiel montrées en cartes, et « Recherche de l'app » quand
  /// une recherche est préparée. La liste est écrite par le serveur à partir de nos données, jamais par Albert.
  final List<String> sources;

  /// Les questions « Pour aller plus loin », dites par le jeune. Trois au plus.
  final List<String> suites;

  static List<String> _sources(Object? json) {
    final titres = <String>{};
    for (final source in json is List<dynamic> ? json : const <dynamic>[]) {
      if (source is! Map<String, dynamic>) continue;
      // La recherche de l'app porte le même nom partout dans Lumo, avec ou sans Albert.
      final titre = source['id'] == _sourceRecherche ? PocAssistantTextes.sourceRecherche : _texte(source['titre'], 80);
      if (titre != null) titres.add(titre);
      if (titres.length == _sourcesAuPlus) break;
    }
    return titres.toList();
  }

  static PocAssistantRechercheComprise? _recherche(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final type = switch (json['type']) {
      'offres_emploi' => PocAssistantTypeRecherche.offresEmploi,
      'offres_alternance' => PocAssistantTypeRecherche.offresAlternance,
      'offres_service_civique' => PocAssistantTypeRecherche.offresServiceCivique,
      'immersion' => PocAssistantTypeRecherche.immersion,
      'evenements' => PocAssistantTypeRecherche.evenements,
      _ => null,
    };
    if (type == null) return null;
    return PocAssistantRechercheComprise(
      type: type,
      motsCles: _texte(json['motsCles'], 60) ?? '',
      commune: _texte(json['commune'], 60) ?? '',
    );
  }
}

/// Ce que le serveur rend pour la photo d'un CV : un avis, ou une phrase qui dit que l'image n'a pas pu être lue.
class PocAssistantAlbertAvisCv {
  const PocAssistantAlbertAvisCv({
    required this.lu,
    required this.texte,
    this.conseils = const [],
    this.question,
    this.finNonLue = false,
    this.cartes = const [],
  });

  static const _conseilsAuPlus = 5;
  static const _cartesAuPlus = 2;

  /// Lève [PocAssistantAlbertErreur] si la réponse n'a pas la forme attendue.
  factory PocAssistantAlbertAvisCv.depuisJson(Map<String, dynamic> json) {
    final lu = json['lu'];
    final cartes = json['cartes'];
    if (json['categorie'] != PocAssistantAlbertCategorie.cvEntretien.code ||
        lu is! bool ||
        (cartes != null && cartes is! List<dynamic>)) {
      throw const PocAssistantAlbertErreur('reponse_illisible');
    }
    if (!lu) {
      final texte = _redige(json['reponse'], 600);
      if (texte == null) throw const PocAssistantAlbertErreur('reponse_illisible');
      return PocAssistantAlbertAvisCv(lu: false, texte: texte);
    }
    final pointFort = _redige(json['pointFort'], 600);
    final bruts = json['conseils'];
    final conseils = <PocAssistantConseilCv>[];
    for (final conseil in bruts is List<dynamic> ? bruts : const <dynamic>[]) {
      if (conseil is! Map<String, dynamic>) continue;
      final quoi = _redige(conseil['quoi'], 500);
      if (quoi == null) continue;
      conseils.add(PocAssistantConseilCv(quoi: quoi, exemple: _redige(conseil['exemple'], 500)));
      if (conseils.length == _conseilsAuPlus) break;
    }
    if (pointFort == null || conseils.isEmpty) throw const PocAssistantAlbertErreur('reponse_illisible');
    return PocAssistantAlbertAvisCv(
      lu: true,
      texte: pointFort,
      conseils: conseils,
      question: _redige(json['question'], 400),
      finNonLue: json['finNonLue'] == true,
      cartes: _cartes(cartes, _cartesAuPlus),
    );
  }

  /// Faux quand le serveur n'a pas reconnu un CV sur l'image : [texte] le dit, et il n'y a pas de conseil.
  final bool lu;

  /// Ce qui est déjà bien dans le CV, rédigé par Albert ; ou la phrase du serveur quand l'image n'a pas été lue.
  final String texte;
  final List<PocAssistantConseilCv> conseils;
  final String? question;

  /// Vrai quand le CV était trop long pour être lu jusqu'au bout.
  final bool finNonLue;

  /// Des lignes du référentiel sur le CV, choisies par le serveur.
  final List<PocAssistantAlbertCarte> cartes;
}

/// Une question du recruteur et la réponse du jeune. Le serveur ne garde rien : à chaque étape, l'app lui renvoie
/// tout l'entretien.
class PocAssistantAlbertEchange {
  const PocAssistantAlbertEchange({required this.question, required this.reponse});

  final String question;
  final String reponse;

  Map<String, dynamic> toJson() => {'question': question, 'reponse': reponse};
}

/// Une étape de l'entraînement à un entretien : le retour sur la dernière réponse, puis la question suivante ou le
/// bilan.
class PocAssistantAlbertEtape {
  const PocAssistantAlbertEtape({
    required this.numero,
    required this.sur,
    this.retour,
    this.question,
    this.bilan,
    this.cartes = const [],
  }) : detresse = false;

  /// Le serveur a vu des mots de détresse : l'app affiche son message de sécurité, et l'entraînement s'arrête.
  const PocAssistantAlbertEtape.detresse()
    : detresse = true,
      numero = 0,
      sur = 0,
      retour = null,
      question = null,
      bilan = null,
      cartes = const [];

  static const _questionsAuPlus = 10;
  static const _cartesAuPlus = 2;

  /// Lève [PocAssistantAlbertErreur] si la réponse n'a pas la forme attendue.
  factory PocAssistantAlbertEtape.depuisJson(Map<String, dynamic> json) {
    final categorie = PocAssistantAlbertCategorie.depuis(json['categorie']);
    if (categorie == PocAssistantAlbertCategorie.detresse) return const PocAssistantAlbertEtape.detresse();
    final numero = json['numero'];
    final sur = json['sur'];
    final cartes = json['cartes'];
    if (categorie != PocAssistantAlbertCategorie.cvEntretien ||
        numero is! int ||
        sur is! int ||
        numero < 1 ||
        numero > sur ||
        sur > _questionsAuPlus ||
        (cartes != null && cartes is! List<dynamic>)) {
      throw const PocAssistantAlbertErreur('reponse_illisible');
    }
    final bilan = _bilan(json['bilan']);
    final question = bilan == null ? _redige(json['question'], 500) : null;
    // Une étape pose une question ou fait le bilan : sinon, l'entretien ne pourrait ni continuer ni finir.
    if (bilan == null && question == null) throw const PocAssistantAlbertErreur('reponse_illisible');
    return PocAssistantAlbertEtape(
      numero: numero,
      sur: sur,
      retour: _redige(json['retour'], 900),
      question: question,
      bilan: bilan,
      cartes: _cartes(cartes, _cartesAuPlus),
    );
  }

  final bool detresse;

  /// Numéro de la question posée (ou de la dernière, au moment du bilan), et nombre de questions de l'entretien.
  final int numero;
  final int sur;

  /// L'avis d'Albert sur la dernière réponse du jeune ; null avant la première question.
  final String? retour;

  /// La question suivante ; null au moment du bilan.
  final String? question;
  final PocAssistantBilanEntretien? bilan;

  /// Au moment du bilan, des lignes du référentiel sur l'entretien, choisies par le serveur.
  final List<PocAssistantAlbertCarte> cartes;

  static PocAssistantBilanEntretien? _bilan(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final pointsForts = _redige(json['pointsForts'], 700);
    final aTravailler = _redige(json['aTravailler'], 700);
    if (pointsForts == null || aTravailler == null) return null;
    return PocAssistantBilanEntretien(
      pointsForts: pointsForts,
      aTravailler: aTravailler,
      encouragement: _redige(json['encouragement'], 400),
    );
  }
}

/// Lumo : le message de relance d'une candidature, rédigé par Albert et vérifié par le serveur.
class PocAssistantAlbertRelance {
  const PocAssistantAlbertRelance({required this.message, required this.conseils});

  /// Lève [PocAssistantAlbertErreur] si la réponse n'a pas la forme attendue.
  factory PocAssistantAlbertRelance.depuisJson(Map<String, dynamic> json) {
    final message = _redige(json['message'], 700);
    final conseils = _redige(json['conseils'], 240);
    if (json['ok'] != true || message == null || conseils == null) {
      throw const PocAssistantAlbertErreur('reponse_illisible');
    }
    return PocAssistantAlbertRelance(message: message, conseils: conseils);
  }

  /// Le message à envoyer au recruteur. Sa dernière ligne est « [Ton prénom et ton nom] », que le jeune remplace.
  final String message;

  /// Comment l'envoyer, au tutoiement.
  final String conseils;
}

/// Un échange passé, renvoyé au serveur pour que « et à Roubaix ? » se comprenne.
class PocAssistantAlbertTour {
  const PocAssistantAlbertTour.jeune(this.texte) : role = 'jeune';

  const PocAssistantAlbertTour.assistant(this.texte) : role = 'assistant';

  final String role;
  final String texte;

  Map<String, dynamic> toJson() => {'role': role, 'texte': texte};
}

/// Le serveur est éteint, Albert ne répond pas, ou la réponse est illisible. [code] ne contient jamais le message.
class PocAssistantAlbertErreur implements Exception {
  const PocAssistantAlbertErreur(this.code);

  final String code;

  @override
  String toString() => 'PocAssistantAlbertErreur($code)';
}

/// Le serveur de l'assistant. Les tests en branchent un faux.
abstract interface class PocAssistantAlbertClient {
  /// Le serveur reçoit le profil, les derniers échanges et le message : rien d'autre (ni prénom, ni identifiant, ni
  /// jeton de connexion).
  Future<PocAssistantAlbertReponse> demander({
    required PocAssistantProfil profil,
    required List<PocAssistantAlbertTour> historique,
    required String message,
  });

  /// La photo d'un CV. Le serveur la fait lire par Albert, masque les coordonnées, puis fait rédiger l'avis. La photo
  /// part avec le profil, et rien d'autre.
  Future<PocAssistantAlbertAvisCv> avisSurCv({required PocAssistantProfil profil, required Uint8List image});

  /// Une étape de l'entraînement à un entretien : le poste visé et tout l'entretien jusqu'ici. Sans échange, le
  /// serveur rend la première question.
  Future<PocAssistantAlbertEtape> entretien({
    required PocAssistantProfil profil,
    required String poste,
    required List<PocAssistantAlbertEchange> echanges,
  });

  /// Lumo : le message de relance d'une candidature. Le serveur reçoit le poste, l'entreprise et le nombre de jours.
  /// Le profil sert à son journal ; il ne part pas à Albert, et le message ne dit rien du jeune.
  Future<PocAssistantAlbertRelance> relance({
    required PocAssistantProfil profil,
    required PocAssistantCandidature candidature,
  });
}

class PocAssistantAlbertHttp implements PocAssistantAlbertClient {
  // Un client à part : il n'a aucun des ajouts de celui de l'app (jeton de connexion, mode démo, en-têtes).
  PocAssistantAlbertHttp(Uri adresse)
    : _dio = Dio(
        BaseOptions(
          baseUrl: adresse.toString(),
          connectTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
          // Albert répond en 3 à 5 secondes le plus souvent, parfois en 15.
          receiveTimeout: const Duration(seconds: 45),
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );

  final Dio _dio;

  @override
  Future<PocAssistantAlbertReponse> demander({
    required PocAssistantProfil profil,
    required List<PocAssistantAlbertTour> historique,
    required String message,
  }) {
    // Le texte du message ne s'écrit jamais dans le journal.
    Log.i('Assistant Albert : demande envoyée au serveur du PC (${historique.length} message(s) de contexte)');
    return _poster(
      '/assistant/message',
      {
        'profil': profil.toJson(),
        'historique': [for (final tour in historique) tour.toJson()],
        'message': message,
      },
      lire: PocAssistantAlbertReponse.depuisJson,
      resume: (reponse) => 'réponse « ${reponse.categorie.code} »',
    );
  }

  @override
  Future<PocAssistantAlbertAvisCv> avisSurCv({required PocAssistantProfil profil, required Uint8List image}) {
    // Ni la photo ni ce qu'elle contient ne s'écrivent dans le journal : seulement son poids.
    Log.i('Assistant Albert : photo d’un CV envoyée au serveur du PC (${(image.length / 1024).round()} Ko)');
    return _poster(
      '/assistant/cv',
      {
        'profil': profil.toJson(),
        'image': {'base64': base64Encode(image)},
      },
      lire: PocAssistantAlbertAvisCv.depuisJson,
      resume: (avis) => avis.lu ? 'avis sur le CV en ${avis.conseils.length} conseil(s)' : 'image non lue comme un CV',
      // Albert lit l'image, puis rédige l'avis : 8 secondes le plus souvent, bien plus quand il est chargé.
      options: Options(sendTimeout: const Duration(seconds: 30), receiveTimeout: const Duration(seconds: 120)),
    );
  }

  @override
  Future<PocAssistantAlbertEtape> entretien({
    required PocAssistantProfil profil,
    required String poste,
    required List<PocAssistantAlbertEchange> echanges,
  }) {
    // Ni le poste ni les réponses du jeune ne s'écrivent dans le journal.
    Log.i('Assistant Albert : entretien, étape envoyée au serveur du PC (${echanges.length} réponse(s))');
    return _poster(
      '/assistant/entretien',
      {
        'profil': profil.toJson(),
        'poste': poste,
        'echanges': [for (final echange in echanges) echange.toJson()],
      },
      lire: PocAssistantAlbertEtape.depuisJson,
      resume: (etape) => etape.detresse
          ? 'entretien arrêté (message de sécurité)'
          : etape.bilan != null
          ? 'bilan de l’entretien'
          : 'question ${etape.numero} sur ${etape.sur}',
    );
  }

  @override
  Future<PocAssistantAlbertRelance> relance({
    required PocAssistantProfil profil,
    required PocAssistantCandidature candidature,
  }) {
    // Ni le poste ni l'entreprise ne s'écrivent dans le journal.
    Log.i('Assistant Albert : relance d’une candidature demandée au serveur du PC');
    return _poster(
      '/assistant/relance',
      {
        'profil': profil.toJson(),
        'candidature': {
          'poste': candidature.poste,
          'entreprise': candidature.entreprise,
          'jours': candidature.jours.clamp(1, 90),
        },
      },
      lire: PocAssistantAlbertRelance.depuisJson,
      resume: (relance) => 'message de relance (${relance.message.length} caractères)',
    );
  }

  /// Envoie une demande au serveur et relit sa réponse. [resume] dit ce qui est revenu, sans rien du contenu.
  Future<T> _poster<T>(
    String chemin,
    Map<String, dynamic> donnees, {
    required T Function(Map<String, dynamic> corps) lire,
    required String Function(T resultat) resume,
    Options? options,
  }) async {
    final chrono = Stopwatch()..start();
    try {
      final reponse = await _dio.post<dynamic>(chemin, data: donnees, options: options);
      final corps = reponse.data;
      if (corps is! Map<String, dynamic>) throw const PocAssistantAlbertErreur('reponse_illisible');
      final resultat = lire(corps);
      Log.i('Assistant Albert : ${resume(resultat)} en ${chrono.elapsedMilliseconds} ms');
      return resultat;
    } on DioException catch (erreur) {
      final corps = erreur.response?.data;
      final code = corps is Map<String, dynamic> && corps['erreur'] is String
          ? corps['erreur'] as String
          : switch (erreur.type) {
              DioExceptionType.connectionError || DioExceptionType.connectionTimeout => 'serveur_injoignable',
              DioExceptionType.receiveTimeout || DioExceptionType.sendTimeout => 'trop_long',
              _ => 'echec',
            };
      Log.i('Assistant Albert : pas de réponse ($code) après ${chrono.elapsedMilliseconds} ms');
      throw PocAssistantAlbertErreur(code);
    } on PocAssistantAlbertErreur catch (erreur) {
      Log.i('Assistant Albert : pas de réponse (${erreur.code}) après ${chrono.elapsedMilliseconds} ms');
      rethrow;
    }
  }
}

/// Les cartes du serveur qui ont la forme attendue, [max] au plus.
List<PocAssistantAlbertCarte> _cartes(Object? json, int max) {
  return [
    for (final carte in (json is List<dynamic> ? json : const <dynamic>[]).take(max))
      ?PocAssistantAlbertCarte.depuisJson(carte),
  ];
}

/// Les textes rédigés non vides d'une liste, [max] au plus, chacun coupé à [longueur] caractères.
List<String> _textes(Object? json, int max, int longueur) {
  return [
    for (final texte in json is List<dynamic> ? json : const <dynamic>[]) ?_redige(texte, longueur),
  ].take(max).toList();
}

/// Un texte rédigé par Albert, coupé comme [_texte]. Albert écrit des apostrophes droites : elles deviennent celles
/// de l'app (« ’ »). Les lignes du référentiel, elles, gardent leur écriture : ce sont les mêmes que dans le plan.
String? _redige(Object? valeur, int max) => _texte(valeur, max)?.replaceAll("'", '’');

/// Un texte non vide, coupé à [max] caractères ; null sinon.
String? _texte(Object? valeur, int max) {
  if (valeur is! String) return null;
  final texte = valeur.trim();
  if (texte.isEmpty) return null;
  return texte.length > max ? texte.substring(0, max) : texte;
}

/// L'app n'ouvre qu'une adresse « https:// » complète.
String? _lien(Object? valeur) {
  if (valeur is! String) return null;
  final texte = valeur.trim();
  if (texte.length > 500 || !texte.startsWith('https://')) return null;
  final uri = Uri.tryParse(texte);
  return uri == null || uri.host.isEmpty ? null : texte;
}
