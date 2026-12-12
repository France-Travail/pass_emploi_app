import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_state.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_fil.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_albert.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_cartes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_conversation.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fil.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_marque.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_photo.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_reglages_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';
import 'package:redux/redux.dart';

import '../dsl/app_state_dsl.dart';

// Essai « Albert » : aucun de ces tests ne parle à un serveur. Un faux serveur rend des réponses relevées pendant
// l'essai du 07/12/2026 (messages inventés), ou des cartes inventées quand un cas le demande.

class _Recu {
  const _Recu(this.profil, this.historique, this.message);

  final PocAssistantProfil profil;
  final List<PocAssistantAlbertTour> historique;
  final String message;
}

class _PhotoRecue {
  const _PhotoRecue(this.profil, this.image);

  final PocAssistantProfil profil;
  final Uint8List image;
}

class _EtapeRecue {
  const _EtapeRecue(this.profil, this.poste, this.echanges);

  final PocAssistantProfil profil;
  final String poste;
  final List<PocAssistantAlbertEchange> echanges;

  /// « question → réponse », dans l'ordre.
  List<String> get fil => [for (final echange in echanges) '${echange.question} → ${echange.reponse}'];
}

/// Un faux serveur : il retient ce qu'il reçoit et rend, dans l'ordre, les réponses (ou les pannes) prévues.
class _FauxServeur implements PocAssistantAlbertClient {
  final recus = <_Recu>[];
  final photos = <_PhotoRecue>[];
  final etapes = <_EtapeRecue>[];
  final relances = <PocAssistantCandidature>[];
  final profilsDeRelance = <PocAssistantProfil>[];
  final prevues = <Object>[];

  /// Tant qu'elle n'est pas terminée, le serveur fait attendre sa réponse.
  Completer<void>? attente;

  void repondra(Map<String, dynamic> json) => prevues.add(PocAssistantAlbertReponse.depuisJson(json));

  void rendraLAvis(Map<String, dynamic> json) => prevues.add(PocAssistantAlbertAvisCv.depuisJson(json));

  void rendraLEtape(Map<String, dynamic> json) => prevues.add(PocAssistantAlbertEtape.depuisJson(json));

  void rendraLaRelance(Map<String, dynamic> json) => prevues.add(PocAssistantAlbertRelance.depuisJson(json));

  void tomberaEnPanne() => prevues.add(const PocAssistantAlbertErreur('serveur_injoignable'));

  /// La réponse prévue suivante, si elle est du type demandé ; sinon c'est une panne.
  Future<T> _suivante<T extends Object>() async {
    await attente?.future;
    final suivante = prevues.removeAt(0);
    if (suivante is T) return suivante;
    throw suivante;
  }

  @override
  Future<PocAssistantAlbertReponse> demander({
    required PocAssistantProfil profil,
    required List<PocAssistantAlbertTour> historique,
    required String message,
  }) {
    recus.add(_Recu(profil, historique, message));
    return _suivante();
  }

  @override
  Future<PocAssistantAlbertAvisCv> avisSurCv({required PocAssistantProfil profil, required Uint8List image}) {
    photos.add(_PhotoRecue(profil, image));
    return _suivante();
  }

  @override
  Future<PocAssistantAlbertEtape> entretien({
    required PocAssistantProfil profil,
    required String poste,
    required List<PocAssistantAlbertEchange> echanges,
  }) {
    etapes.add(_EtapeRecue(profil, poste, echanges));
    return _suivante();
  }

  @override
  Future<PocAssistantAlbertRelance> relance({
    required PocAssistantProfil profil,
    required PocAssistantCandidature candidature,
  }) {
    profilsDeRelance.add(profil);
    relances.add(candidature);
    return _suivante();
  }
}

/// De fausses photos du téléphone : le jeune choisit [image], referme sans choisir (null), ou l'accès est refusé.
class _FaussesPhotos implements PocAssistantPhoto {
  Uint8List? image;
  bool accesRefuse = false;
  int ouvertures = 0;

  @override
  Future<Uint8List?> choisir() async {
    ouvertures++;
    if (accesRefuse) throw PlatformException(code: 'photo_access_denied');
    return image;
  }
}

/// Un magasin qui retient ce qui lui est envoyé. Lui envoyer un [AppState] remplace l'état.
class _Magasin {
  _Magasin(AppState etat) {
    store = Store<AppState>(
      (state, dynamic action) => action is AppState ? action : state,
      initialState: etat,
      middleware: [
        (Store<AppState> store, dynamic action, NextDispatcher next) {
          if (action is! AppState) actions.add(action);
          next(action);
        },
      ],
    );
  }

  late final Store<AppState> store;
  final actions = <dynamic>[];
}

const _textePermis = 'Il existe des solutions pour t’aider financièrement.';
const _texteOrdinateur = 'Ce service permet d’avoir un ordinateur reconditionné à prix solidaire.';
const _lienOrange = 'https://boutique.orange.fr/informations/offre-sociale/';

// Les deux libellés existent dans le plan de la démo (demo-tache-178 et demo-tache-181).
Map<String, dynamic> _reponsePermis() => {
  'categorie': 'services',
  'reponse': _textePermis,
  'cartes': [
    {
      'id': 'p-259',
      'libelle': 'Je me renseigne sur les aides au permis',
      'type': 'CONSEIL',
      'nomService': 'Mes aides France travail',
      'theme': 'PAS_DE_PERMIS',
      'titreObjectif': 'Passer mon permis',
    },
    {
      'id': 'p-262',
      'libelle': 'Je me renseigne sur le permis à 1 euro',
      'type': 'LIEN',
      'url': 'https://www.securite-routiere.gouv.fr/passer-son-permis-de-conduire',
      'nomService': 'Permis à 1 euro',
      'theme': 'PAS_DE_PERMIS',
      'titreObjectif': 'Passer mon permis',
    },
  ],
  'recherche': null,
};

// Cette ligne du référentiel n'est pas dans le plan de la démo, qui n'a pas non plus d'objectif « Ma vie quotidienne ».
Map<String, dynamic> _carteOrange() => {
  'id': 'p-249',
  'libelle': "Je me renseigne sur l'offre coup de pouce internet",
  'type': 'LIEN',
  'url': _lienOrange,
  'nomService': 'Forfait coup de pouce Orange',
  'theme': 'VIE_QUOTIDIENNE',
  'titreObjectif': 'Ma vie quotidienne',
};

Map<String, dynamic> _reponseOrdinateur() => {
  'categorie': 'services',
  'reponse': _texteOrdinateur,
  'cartes': [_carteOrange()],
  'recherche': null,
};

Map<String, dynamic> _reponseSansCarte(String categorie, String texte) => {
  'categorie': categorie,
  'reponse': texte,
  'cartes': <dynamic>[],
  'recherche': null,
};

Map<String, dynamic> _reponseRecherche(
  String type, {
  String motsCles = '',
  String commune = 'Lille',
  List<Map<String, dynamic>> cartes = const [],
}) => {
  'categorie': 'recherche',
  'reponse': 'Je lance la recherche pour toi.',
  'cartes': cartes,
  'recherche': {'type': type, 'motsCles': motsCles, 'commune': commune},
};

// Une image d'un seul pixel : aucun CV, aucune donnée.
final _photoDeCv = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

const _pointFort = 'Ton expérience de vendeuse est claire et bien datée.';
const _conseilsCv = [
  'Ajoute un titre en haut de ton CV.',
  'Précise ce que tu faisais dans chaque expérience.',
  'Mets tes dates au même format partout.',
];
const _exemplesCv = [
  'Vendeuse polyvalente, disponible tout de suite',
  'Accueil des clients, encaissement, mise en rayon',
];
const _questionCv = 'Parles-tu une autre langue que le français ?';
const _imageSansCv =
    'Je n’arrive pas à lire un CV sur cette image. Essaie avec une photo bien droite, nette et bien éclairée, '
    'ou avec une capture d’écran de ton CV.';

// Les deux lignes « CV » du référentiel que le serveur joint à un avis. Aucune n'est dans le plan de la démo.
List<Map<String, dynamic>> _cartesCv() => [
  {
    'id': 'g-105',
    'libelle': "Je suis un atelier en ligne pour m'aider à créer un CV",
    'type': 'LIEN',
    'url': 'https://www.emploi-store.fr/static/esu/services/CV/index.html',
    'nomService': 'B A-BA CV',
    'theme': 'EMPLOI',
    'titreObjectif': 'Trouver un emploi',
  },
  {
    'id': 'g-107',
    'libelle': 'Je crée ou je mets à jour mon CV',
    'type': 'LIEN',
    'url': 'https://cvdesignr.com/fr/cv-curriculum-vitae',
    'nomService': 'CV Designer',
    'theme': 'EMPLOI',
    'titreObjectif': 'Trouver un emploi',
  },
];

// Un avis inventé, à la forme de ceux relevés pendant l'essai du 07/12/2026 (sur un CV inventé lui aussi). Le
// troisième conseil n'a pas d'exemple.
Map<String, dynamic> _avisCv() => {
  'categorie': 'cv_entretien',
  'lu': true,
  'pointFort': _pointFort,
  'conseils': [
    {'quoi': _conseilsCv[0], 'exemple': _exemplesCv[0]},
    {'quoi': _conseilsCv[1], 'exemple': _exemplesCv[1]},
    {'quoi': _conseilsCv[2], 'exemple': ''},
  ],
  'question': _questionCv,
  'finNonLue': false,
  'cartes': _cartesCv(),
};

// L'image n'est pas un CV, ou elle est illisible : la phrase est écrite par le serveur.
Map<String, dynamic> _avisSansCv() => {
  'categorie': 'cv_entretien',
  'lu': false,
  'reponse': _imageSansCv,
  'cartes': <dynamic>[],
};

const _poste = 'vendeur en magasin de sport';
const _questions = [
  'Pour commencer, peux-tu te présenter en quelques mots ?',
  'Pourquoi ce poste de vendeur te plaît-il ?',
  'Raconte-moi une fois où tu as aidé quelqu’un à choisir.',
  'As-tu une question à me poser sur le poste ?',
];
const _retours = [
  'Ta présentation est claire. Ajoute ce que tu cherches aujourd’hui.',
  'Tu montres ta motivation. Donne un exemple précis.',
  'Ton exemple est concret, c’est bien.',
  'Tu termines sur une bonne question.',
];
const _pointsForts = 'Tu donnes des exemples concrets.';
const _aTravailler = 'Parle davantage du poste que tu vises.';
const _encouragement = 'Tu es sur la bonne voie.';

/// La question [numero] de l'entretien, après le retour sur la réponse précédente (aucun avant la première).
Map<String, dynamic> _etape(int numero) => {
  'categorie': 'cv_entretien',
  'numero': numero,
  'sur': 4,
  'retour': numero == 1 ? null : _retours[numero - 2],
  'question': _questions[numero - 1],
  'bilan': null,
  'cartes': <dynamic>[],
};

// Après la quatrième réponse : le dernier retour, le bilan, et les deux lignes « entretien » du référentiel.
Map<String, dynamic> _bilanDEntretien() => {
  'categorie': 'cv_entretien',
  'numero': 4,
  'sur': 4,
  'retour': _retours[3],
  'question': null,
  'bilan': {'pointsForts': _pointsForts, 'aTravailler': _aTravailler, 'encouragement': _encouragement},
  'cartes': [
    {
      'id': 'g-111',
      'libelle': "Je me prépare pour un entretien d'embauche",
      'type': 'LIEN',
      'url': 'https://www.emploi-store.fr/static/esu/services/ENTRETIEN/index.html',
      'nomService': 'B A-BA entretien',
      'theme': 'EMPLOI',
      'titreObjectif': 'Trouver un emploi',
    },
    {
      'id': 'g-112',
      'libelle':
          "Je prends l'habitude de remercier un employeur après un entretien et confirme mon intérêt pour le poste",
      'type': 'CONSEIL',
      'theme': 'EMPLOI',
      'titreObjectif': 'Trouver un emploi',
    },
  ],
};

// Une relance inventée, pour une candidature inventée elle aussi. Sa dernière ligne est à remplacer par le jeune.
const _messageDeRelance =
    'Bonjour,\n\nJ’ai postulé il y a 10 jours à votre offre d’agent logistique en alternance. '
    'Je reste motivé par ce poste et disponible pour un entretien.\n\nCordialement,\n[Ton prénom et ton nom]';
const _conseilsDeRelance = 'Envoie-le par e-mail, ou depuis le site où tu as postulé.';

Map<String, dynamic> _relance() => {'ok': true, 'message': _messageDeRelance, 'conseils': _conseilsDeRelance};

const _pointPermis = 'Le permis à 1 euro par jour est un prêt sans intérêts.';
const _suitesPermis = ['Et le code de la route ?', 'Combien coûte le permis ?'];

// La réponse sur le permis, avec ce que le serveur ajoute depuis le 11/12/2026 : un point clé, les lignes du
// référentiel qu'Albert a reçues, et deux questions pour aller plus loin.
Map<String, dynamic> _reponsePermisComplete() => {
  ..._reponsePermis(),
  'points': [_pointPermis],
  'sources': [
    {'id': 'p-259', 'titre': 'Mes aides France travail'},
    {'id': 'p-262', 'titre': 'Permis à 1 euro'},
  ],
  'suites': _suitesPermis,
};

void main() {
  // Le plan et les événements du jeune fictif sont lus dans assets/mode_demo/.
  TestWidgetsFlutterBinding.ensureInitialized();

  final assistant = PocAssistant.instance;
  final demo = ModeDemoPlanAction.instance;
  const profil = PocAssistantProfil(
    structure: 'france-travail',
    age: 21,
    situation: 'AUTRE',
    commune: 'Lille',
    departement: '59',
  );

  late _FauxServeur serveur;
  late _FaussesPhotos photos;
  late ActionPlan plan;

  setUpAll(() async {
    demo.start(missionLocale: false);
    plan = ActionPlan.fromApiJson(await demo.planJson());
    await assistant.preparer();
  });

  setUp(() {
    demo.start(missionLocale: false);
    serveur = _FauxServeur();
    photos = _FaussesPhotos();
    PocAssistantPhoto.fabrique = () => photos;
    assistant
      ..delaiReponse = Duration.zero
      ..delaiSuite = Duration.zero
      ..brancherAlbert(serveur)
      ..demarrerDemo()
      // Le jeune a déjà activé les rappels de Lumo : ils ne sont pas proposés au milieu de ces conversations. La
      // proposition a ses tests dans poc_assistant_moteur_test.dart, et un ici, sous une réponse d'Albert.
      ..reglerRappelsAccueil(true);
  });

  tearDown(() {
    assistant.brancherAlbert(null);
    PocAssistantPhoto.fabrique = PocAssistantPhotoDuTelephone.new;
  });

  PocAssistantContexte contexte() => PocAssistantContexte(plan: plan, prenom: 'Paul', profil: profil);

  List<PocAssistantMessageIa> reponses() => assistant.fil.whereType<PocAssistantMessageIa>().toList();

  List<PocAssistantMessageIa> reponsesDAlbert() => reponses().where((reponse) => reponse.parAlbert).toList();

  List<String> services(PocAssistantMessageIa reponse) {
    return [for (final piece in reponse.pieces.whereType<PocAssistantPieceService>()) piece.service.id];
  }

  List<String> evenements(PocAssistantMessageIa reponse) {
    return [for (final piece in reponse.pieces.whereType<PocAssistantPieceEvenement>()) piece.evenement.id];
  }

  List<String> libelles() => [for (final choix in assistant.choix) choix.libelle];

  List<String> libellesEnPlus() => [for (final choix in assistant.choixEnPlus) choix.libelle];

  /// Une réponse rapide proposée sous le fil : une « option de question » du bonjour, ou un tag.
  PocAssistantChoix leChoix(PocAssistantGeste geste) {
    return [...assistant.choix, ...assistant.choixEnPlus].firstWhere((choix) => choix.geste == geste);
  }

  /// Ce que le serveur a reçu comme contexte avec la dernière demande : « qui : quoi ».
  List<String> contexteEnvoye() => [for (final tour in serveur.recus.last.historique) '${tour.role} : ${tour.texte}'];

  /// Le serveur rendra les [etapes] premières étapes d'un entretien : quatre questions, puis le bilan.
  void prevoirLEntretien(int etapes) {
    for (var numero = 1; numero <= etapes; numero++) {
      serveur.rendraLEtape(numero == 5 ? _bilanDEntretien() : _etape(numero));
    }
  }

  /// Le jeune touche « M'entraîner à un entretien », donne le poste, puis répond à [reponses] questions.
  Future<void> passerLEntretien({int reponses = 0}) async {
    assistant.ouvrir(contexte());
    await assistant.choisir(
      leChoix(PocAssistantGeste.entretien),
      contexte(),
    );
    await assistant.demander(_poste, contexte());
    for (var numero = 1; numero <= reponses; numero++) {
      await assistant.demander('Réponse $numero', contexte());
    }
  }

  /// La question que l'assistant vient de poser.
  PocAssistantPieceQuestion questionPosee() => reponses().last.pieces.whereType<PocAssistantPieceQuestion>().single;

  group('l’adresse du serveur', () {
    test('seul un serveur qui tourne sur l’appareil lui-même est accepté', () {
      expect(pocAssistantAlbertUri('http://127.0.0.1:4180')?.port, 4180);
      expect(pocAssistantAlbertUri(' http://localhost:4180 ')?.host, 'localhost');

      expect(pocAssistantAlbertUri(''), isNull);
      expect(pocAssistantAlbertUri('pas une adresse'), isNull);
      expect(pocAssistantAlbertUri('https://exemple.fr'), isNull);
      expect(pocAssistantAlbertUri('http://exemple.fr:4180'), isNull);
      expect(pocAssistantAlbertUri('http://192.168.1.20:4180'), isNull);
      expect(pocAssistantAlbertUri('http://10.0.2.2:4180'), isNull);
      expect(pocAssistantAlbertUri('http://127.0.0.1.exemple.fr:4180'), isNull);
      expect(pocAssistantAlbertUri('http://quelquun@127.0.0.1:4180'), isNull);
    });

    test('sans adresse à la compilation, il n’y a pas d’essai : l’assistant reste celui de la démo', () async {
      expect(pocAssistantAlbertAdresse, isEmpty);
      expect(pocAssistantAlbertParDefaut(), isNull);

      assistant.brancherAlbert(pocAssistantAlbertParDefaut());

      expect(assistant.albertDisponible, isFalse);
      expect(assistant.albertActif, isFalse);
      assistant.reglerAlbert(true);
      expect(assistant.albertActif, isFalse);

      assistant.ouvrir(contexte());
      await assistant.demander(PocAssistantTextes.demandePermis, contexte());

      expect(assistant.fil.whereType<PocAssistantLigneSysteme>(), isEmpty);
      expect(reponsesDAlbert(), isEmpty);
      expect(reponses().last.texte, '${PocAssistantTextes.introPermis} ${PocAssistantTextes.actionsDuPlan(2)}');
      expect(serveur.recus, isEmpty);
    });
  });

  group('la réponse du serveur, relue par l’app', () {
    test('une réponse complète', () {
      final reponse = PocAssistantAlbertReponse.depuisJson(
        _reponseRecherche('offres_alternance', motsCles: 'boulangerie', commune: 'Roubaix', cartes: [_carteOrange()]),
      );

      expect(reponse.categorie, PocAssistantAlbertCategorie.recherche);
      expect(reponse.texte, 'Je lance la recherche pour toi.');
      expect(reponse.recherche?.type, PocAssistantTypeRecherche.offresAlternance);
      expect(reponse.recherche?.motsCles, 'boulangerie');
      expect(reponse.recherche?.commune, 'Roubaix');
      final carte = reponse.cartes.single;
      expect(carte.id, 'p-249');
      expect(carte.type, ActionPlanActionKind.link);
      expect(carte.url, _lienOrange);
      expect(carte.nomService, 'Forfait coup de pouce Orange');
      expect(carte.theme, 'VIE_QUOTIDIENNE');
      expect(carte.titreObjectif, 'Ma vie quotidienne');
    });

    test('toutes les catégories du serveur sont connues', () {
      for (final code in const [
        'services',
        'recherche',
        'cv_entretien',
        'precision',
        'rien_trouve',
        'hors_sujet',
        'salutation',
        'detresse',
      ]) {
        expect(PocAssistantAlbertCategorie.depuis(code)?.code, code);
      }
      expect(PocAssistantAlbertCategorie.depuis('autre'), isNull);
      expect(PocAssistantAlbertCategorie.depuis(null), isNull);
    });

    test('une réponse sans catégorie connue, sans texte ou mal formée est refusée', () {
      const refus = TypeMatcher<PocAssistantAlbertErreur>();
      expect(() => PocAssistantAlbertReponse.depuisJson(_reponseSansCarte('inconnue', 'Bonjour')), throwsA(refus));
      expect(() => PocAssistantAlbertReponse.depuisJson(_reponseSansCarte('services', '   ')), throwsA(refus));
      expect(() => PocAssistantAlbertReponse.depuisJson({'categorie': 'services'}), throwsA(refus));
      expect(
        () => PocAssistantAlbertReponse.depuisJson({'categorie': 'services', 'reponse': 'Voilà', 'cartes': 'p-1'}),
        throwsA(refus),
      );
    });

    test('seul un lien « https:// » complet peut s’ouvrir : sinon la carte devient un conseil', () {
      Map<String, dynamic> avec(Object? url) => {
        ..._reponseOrdinateur(),
        'cartes': [
          {..._carteOrange(), 'url': url},
        ],
      };

      for (final url in <Object?>[
        'http://boutique.orange.fr/',
        'javascript:alert(1)',
        'tel:0123456789',
        'intent://ouvrir',
        'https://',
        '',
        42,
        null,
      ]) {
        final carte = PocAssistantAlbertReponse.depuisJson(avec(url)).cartes.single;
        expect(carte.url, isNull, reason: '$url');
        expect(carte.type, ActionPlanActionKind.advice, reason: '$url');
      }
    });

    test('un écran de l’application connu donne une carte « Dans l’application »', () {
      final reponse = PocAssistantAlbertReponse.depuisJson({
        ..._reponseOrdinateur(),
        'cartes': [
          {'id': 'p-50', 'libelle': 'Je participe à un forum', 'type': 'NAVIGATION', 'ecranApp': 'EVENEMENTS'},
          {'id': 'p-51', 'libelle': 'Je prends rendez-vous', 'type': 'NAVIGATION', 'ecranApp': 'ECRAN_INCONNU'},
        ],
      });

      expect(reponse.cartes[0].type, ActionPlanActionKind.app);
      expect(reponse.cartes[0].ecran, ActionPlanScreen.evenements);
      // Sans thème ni titre, l'action irait dans « Mes démarches ».
      expect(reponse.cartes[0].theme, 'VIE_QUOTIDIENNE');
      expect(reponse.cartes[0].titreObjectif, 'Mes démarches');
      expect(reponse.cartes[1].type, ActionPlanActionKind.advice);
      expect(reponse.cartes[1].ecran, isNull);
    });

    test('trois cartes au plus ; une carte sans identifiant ou sans libellé n’est pas montrée', () {
      final reponse = PocAssistantAlbertReponse.depuisJson({
        ..._reponseOrdinateur(),
        'cartes': [
          {'libelle': 'Sans identifiant'},
          {'id': 'p-1'},
          {'id': 'p 2 <script>', 'libelle': 'Identifiant inattendu'},
          {'id': 'p-4', 'libelle': 'Hors des trois premières'},
        ],
      });
      expect(reponse.cartes, isEmpty);

      final quatre = PocAssistantAlbertReponse.depuisJson({
        ..._reponseOrdinateur(),
        'cartes': [
          for (var i = 1; i <= 4; i++) {'id': 'p-$i', 'libelle': 'Action $i'},
        ],
      });
      expect([for (final carte in quatre.cartes) carte.id], ['p-1', 'p-2', 'p-3']);
    });

    test('une recherche d’un type inconnu est ignorée', () {
      final reponse = PocAssistantAlbertReponse.depuisJson(_reponseRecherche('aucune'));

      expect(reponse.recherche, isNull);
      expect(reponse.texte, 'Je lance la recherche pour toi.');
    });

    test('les points clés, les sources et les suites : en nombre limité, sans doublon ni élément vide', () {
      final reponse = PocAssistantAlbertReponse.depuisJson({
        ..._reponsePermis(),
        'points': [_pointPermis, '   ', 42, 'Ta Mission Locale peut t’aider.', 'Un troisième point.'],
        'sources': [
          {'id': 'p-259', 'titre': 'Mes aides France travail'},
          {'id': 'p-262', 'titre': 'Permis à 1 euro'},
          {'id': 'p-263', 'titre': 'Permis à 1 euro'},
          {'id': 'recherche', 'titre': 'Un autre nom pour la recherche'},
          {'id': 'p-264'},
          'un texte seul',
          {'id': 'p-265', 'titre': 'Aide au permis de la région'},
          {'id': 'p-266', 'titre': 'Une cinquième source'},
        ],
        'suites': [..._suitesPermis, '', 'Où trouver une auto-école ?', 'Une quatrième question ?'],
      });

      expect(reponse.points, [_pointPermis, 'Ta Mission Locale peut t’aider.']);
      // Quatre au plus, une fois chacune ; la recherche de l'app garde le nom que Lumo lui donne partout.
      expect(reponse.sources, [
        'Mes aides France travail',
        'Permis à 1 euro',
        PocAssistantTextes.sourceRecherche,
        'Aide au permis de la région',
      ]);
      expect(reponse.suites, [..._suitesPermis, 'Où trouver une auto-école ?']);
    });

    test('un point clé ou une suite trop longs sont coupés', () {
      final reponse = PocAssistantAlbertReponse.depuisJson({
        ..._reponsePermis(),
        'points': ['p' * 200],
        'suites': ['s' * 200],
      });

      expect(reponse.points.single, hasLength(110));
      expect(reponse.suites.single, hasLength(45));
    });

    test('un serveur plus ancien n’envoie ni points, ni sources, ni suites : la réponse se lit sans eux', () {
      final reponse = PocAssistantAlbertReponse.depuisJson(_reponsePermis());

      expect(reponse.texte, _textePermis);
      expect(reponse.points, isEmpty);
      expect(reponse.sources, isEmpty);
      expect(reponse.suites, isEmpty);
    });

    test('les apostrophes droites d’Albert deviennent celles de l’app ; le référentiel garde les siennes', () {
      final reponse = PocAssistantAlbertReponse.depuisJson({
        'categorie': 'services',
        'reponse': "Je t'aide à trouver ton contrat. L'alternance, c'est possible.",
        'cartes': [
          {'id': 'p-9', 'libelle': "Je me renseigne sur l'alternance", 'nomService': "Le guide de l'alternant"},
        ],
        'points': ["L'alternance mêle cours et travail en entreprise."],
        'sources': [
          {'id': 'p-9', 'titre': "Le guide de l'alternant"},
        ],
        'suites': ["C'est quoi, l'apprentissage ?"],
      });

      expect(reponse.texte, 'Je t’aide à trouver ton contrat. L’alternance, c’est possible.');
      expect(reponse.points, ['L’alternance mêle cours et travail en entreprise.']);
      expect(reponse.suites, ['C’est quoi, l’apprentissage ?']);
      // Les lignes du référentiel s'écrivent comme dans le plan du jeune : elles ne sont pas retouchées.
      expect(reponse.cartes.single.libelle, "Je me renseigne sur l'alternance");
      expect(reponse.cartes.single.nomService, "Le guide de l'alternant");
      expect(reponse.sources, ["Le guide de l'alternant"]);

      final relance = PocAssistantAlbertRelance.depuisJson({
        'ok': true,
        'message': "Ce poste m'intéresse toujours.",
        'conseils': "Envoie-le aujourd'hui.",
      });
      expect(relance.message, 'Ce poste m’intéresse toujours.');
      expect(relance.conseils, 'Envoie-le aujourd’hui.');
    });

    test('une relance : le message et la façon de l’envoyer ; incomplète, elle est refusée', () {
      final relance = PocAssistantAlbertRelance.depuisJson(_relance());

      expect(relance.message, _messageDeRelance);
      expect(relance.conseils, _conseilsDeRelance);

      const refus = TypeMatcher<PocAssistantAlbertErreur>();
      expect(() => PocAssistantAlbertRelance.depuisJson({..._relance(), 'ok': false}), throwsA(refus));
      expect(() => PocAssistantAlbertRelance.depuisJson({..._relance(), 'message': ' '}), throwsA(refus));
      expect(() => PocAssistantAlbertRelance.depuisJson({..._relance(), 'conseils': null}), throwsA(refus));
      expect(() => PocAssistantAlbertRelance.depuisJson({'erreur': 'albert_indisponible'}), throwsA(refus));
    });

    test('un avis sur un CV : le point fort, les conseils, la question et les cartes', () {
      final avis = PocAssistantAlbertAvisCv.depuisJson({..._avisCv(), 'finNonLue': true});

      expect(avis.lu, isTrue);
      expect(avis.texte, _pointFort);
      expect([for (final conseil in avis.conseils) conseil.quoi], _conseilsCv);
      expect([for (final conseil in avis.conseils) conseil.exemple], [..._exemplesCv, null]);
      expect(avis.question, _questionCv);
      expect(avis.finNonLue, isTrue);
      expect([for (final carte in avis.cartes) carte.id], ['g-105', 'g-107']);
      expect(avis.cartes.first.type, ActionPlanActionKind.link);
      expect(avis.cartes.first.theme, 'EMPLOI');
      expect(avis.cartes.first.titreObjectif, 'Trouver un emploi');
    });

    test('une image qui n’est pas un CV : la phrase du serveur, sans conseil ni carte', () {
      final avis = PocAssistantAlbertAvisCv.depuisJson({..._avisSansCv(), 'cartes': _cartesCv()});

      expect(avis.lu, isFalse);
      expect(avis.texte, _imageSansCv);
      expect(avis.conseils, isEmpty);
      expect(avis.question, isNull);
      expect(avis.cartes, isEmpty);
    });

    test('cinq conseils et deux cartes au plus ; un conseil sans texte n’est pas montré', () {
      final avis = PocAssistantAlbertAvisCv.depuisJson({
        ..._avisCv(),
        'conseils': [
          {'exemple': 'Un exemple sans conseil'},
          {'quoi': '   '},
          'un texte seul',
          for (var i = 1; i <= 6; i++) {'quoi': 'Conseil $i'},
        ],
        'question': 42,
        'cartes': [..._cartesCv(), _carteOrange()],
      });

      expect([for (final conseil in avis.conseils) conseil.quoi], [for (var i = 1; i <= 5; i++) 'Conseil $i']);
      expect(avis.question, isNull);
      expect(avis.finNonLue, isFalse);
      expect([for (final carte in avis.cartes) carte.id], ['g-105', 'g-107']);
    });

    test('un avis sans point fort, sans conseil, ou qui n’en est pas un, est refusé', () {
      const refus = TypeMatcher<PocAssistantAlbertErreur>();
      expect(() => PocAssistantAlbertAvisCv.depuisJson({..._avisCv(), 'pointFort': ' '}), throwsA(refus));
      expect(() => PocAssistantAlbertAvisCv.depuisJson({..._avisCv(), 'conseils': <dynamic>[]}), throwsA(refus));
      expect(() => PocAssistantAlbertAvisCv.depuisJson({..._avisCv(), 'lu': 'oui'}), throwsA(refus));
      expect(() => PocAssistantAlbertAvisCv.depuisJson({..._avisCv(), 'categorie': 'services'}), throwsA(refus));
      expect(() => PocAssistantAlbertAvisCv.depuisJson({..._avisCv(), 'cartes': 'g-105'}), throwsA(refus));
      expect(() => PocAssistantAlbertAvisCv.depuisJson({..._avisSansCv(), 'reponse': ''}), throwsA(refus));
      // Une réponse à une demande ordinaire n'est pas un avis.
      expect(() => PocAssistantAlbertAvisCv.depuisJson(_reponsePermis()), throwsA(refus));
    });

    test('une étape d’entretien : une question, avec ou sans retour sur la réponse précédente', () {
      final premiere = PocAssistantAlbertEtape.depuisJson(_etape(1));
      final deuxieme = PocAssistantAlbertEtape.depuisJson(_etape(2));

      expect((premiere.numero, premiere.sur), (1, 4));
      expect(premiere.retour, isNull);
      expect(premiere.question, _questions[0]);
      expect(premiere.bilan, isNull);
      expect(premiere.detresse, isFalse);
      expect(premiere.cartes, isEmpty);
      expect(deuxieme.numero, 2);
      expect(deuxieme.retour, _retours[0]);
      expect(deuxieme.question, _questions[1]);
    });

    test('la dernière étape : le bilan et ses cartes, sans nouvelle question', () {
      final etape = PocAssistantAlbertEtape.depuisJson({..._bilanDEntretien(), 'question': 'Une question en trop ?'});

      expect((etape.numero, etape.sur), (4, 4));
      expect(etape.retour, _retours[3]);
      expect(etape.question, isNull);
      expect(etape.bilan?.pointsForts, _pointsForts);
      expect(etape.bilan?.aTravailler, _aTravailler);
      expect(etape.bilan?.encouragement, _encouragement);
      expect([for (final carte in etape.cartes) carte.id], ['g-111', 'g-112']);
      expect(etape.cartes.last.type, ActionPlanActionKind.advice);
    });

    test('une détresse vue par le serveur pendant un entretien', () {
      final etape = PocAssistantAlbertEtape.depuisJson(_reponseSansCarte('detresse', 'Ce que tu vis est important.'));

      expect(etape.detresse, isTrue);
      expect(etape.retour, isNull);
      expect(etape.question, isNull);
      expect(etape.bilan, isNull);
    });

    test('une étape sans question ni bilan, ou au numéro impossible, est refusée', () {
      const refus = TypeMatcher<PocAssistantAlbertErreur>();
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'question': null}), throwsA(refus));
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'question': '  '}), throwsA(refus));
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'numero': 0}), throwsA(refus));
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'numero': 5}), throwsA(refus));
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'numero': '2'}), throwsA(refus));
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'numero': 12, 'sur': 40}), throwsA(refus));
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'categorie': 'services'}), throwsA(refus));
      expect(() => PocAssistantAlbertEtape.depuisJson({..._etape(2), 'cartes': 'g-111'}), throwsA(refus));
      // Un bilan sans point à travailler n'en est pas un ; sans question non plus, il n'y a rien à afficher.
      expect(
        () => PocAssistantAlbertEtape.depuisJson({
          ..._bilanDEntretien(),
          'bilan': {'pointsForts': _pointsForts},
        }),
        throwsA(refus),
      );
    });
  });

  group('ce que le serveur reçoit du jeune', () {
    final naissance = DateTime(2005, 3, 14);
    const lille = QuestionnaireCommune(code: '59350', nom: 'Lille', codePostal: '59000');

    AppState etatAvecQuestionnaire({bool missionLocale = false}) {
      final connecte = missionLocale ? givenState().loggedInMiloUser() : givenState().loggedInPoleEmploiUser();
      return connecte.withDemoMode().withOnboardingQuestionnaire(
        finished: true,
        answers: OnboardingQuestionnaireAnswers(
          prenom: 'Camille',
          dateNaissance: naissance,
          habitation: lille,
          situation: QuestionnaireSituation.autre,
        ),
      );
    }

    test('l’âge, la situation, la commune et la structure : ni prénom, ni nom, ni identifiant', () {
      final etat = etatAvecQuestionnaire();
      final envoye = withClock(Clock.fixed(DateTime(2026, 12, 7)), () => PocAssistantProfil.depuis(etat)).toJson();

      expect(envoye, {
        'structure': 'france-travail',
        'age': 21,
        'situation': 'AUTRE',
        'commune': 'Lille',
        'departement': '59',
      });
      final utilisateur = etat.user()!;
      for (final secret in ['Camille', utilisateur.firstName, utilisateur.lastName, utilisateur.id]) {
        expect(envoye.values, isNot(contains(secret)), reason: secret);
      }
    });

    test('l’âge change le jour de l’anniversaire', () {
      int? ageLe(DateTime jour) {
        return withClock(Clock.fixed(jour), () => PocAssistantProfil.depuis(etatAvecQuestionnaire())).age;
      }

      expect(ageLe(DateTime(2026, 3, 13)), 20);
      expect(ageLe(DateTime(2026, 3, 14)), 21);
    });

    test('un jeune de Mission Locale', () {
      expect(PocAssistantProfil.depuis(etatAvecQuestionnaire(missionLocale: true)).structure, 'mission-locale');
    });

    test('sans questionnaire, seule la structure est connue', () {
      expect(PocAssistantProfil.depuis(givenState().loggedInPoleEmploiUser()).toJson(), {
        'structure': 'france-travail',
      });
      expect(PocAssistantContexte.depuis(etatAvecQuestionnaire()).profil.commune, 'Lille');
    });
  });

  group('la conversation avec Albert', () {
    test('l’ouverture dit que les réponses sont rédigées par Albert', () {
      assistant.ouvrir(contexte());

      final ligne = assistant.fil.whereType<PocAssistantLigneSysteme>().single;
      expect(ligne.texte, PocAssistantTextes.albertActive);
      expect(ligne.information, isTrue);
      expect(reponses().single.parAlbert, isFalse);
      expect(serveur.recus, isEmpty);
    });

    test('la demande part avec le profil, et rien d’autre ; les cartes suivent le plan du jeune', () async {
      assistant.ouvrir(contexte());
      serveur.repondra(_reponsePermis());

      await assistant.demander('  jveux passer le permis mais jai pas de thune ', contexte());

      final recu = serveur.recus.single;
      expect(recu.message, 'jveux passer le permis mais jai pas de thune');
      expect(recu.profil, profil);
      // Le bonjour, écrit à l'avance, contient le prénom : il ne fait pas partie du contexte envoyé.
      expect(reponses().first.titre, contains('Paul'));
      expect(recu.historique, isEmpty);

      final reponse = reponses().last;
      expect(reponse.parAlbert, isTrue);
      expect(reponse.texte, _textePermis);
      // Les deux lignes du référentiel sont déjà dans le plan : les cartes sont celles du plan.
      expect(services(reponse), ['demo-tache-178', 'demo-tache-181']);
      expect(assistant.choix, isEmpty);
      expect(assistant.recherche, isFalse);
    });

    test('une ligne du référentiel absente du plan devient une action à ajouter', () async {
      serveur.repondra(_reponseOrdinateur());

      await assistant.demander("j'ai pas d'ordi pour faire mes candidatures", contexte());

      final service = reponses().last.pieces.whereType<PocAssistantPieceService>().single.service;
      expect(service.id, 'albert-p-249');
      expect(service.idReferentiel, 'p-249');
      expect(service.url, _lienOrange);
      expect(service.theme, 'VIE_QUOTIDIENNE');
      expect(service.titreObjectif, 'Ma vie quotidienne');
      expect(contexte().action(service.id), isNull);
    });

    test('deux lignes qui mènent à la même action du plan ne font qu’une carte', () async {
      final json = _reponsePermis();
      (json['cartes'] as List<dynamic>).add({
        'id': 'p-900',
        'libelle': 'Je me renseigne sur les AIDES au permis !',
        'type': 'CONSEIL',
        'theme': 'PAS_DE_PERMIS',
      });
      serveur.repondra(json);

      await assistant.demander('le permis', contexte());

      expect(services(reponses().last), ['demo-tache-178', 'demo-tache-181']);
    });

    test('seuls les échanges avec Albert servent de contexte ; le point sur le plan reste écrit dans l’app', () async {
      assistant.ouvrir(contexte());
      serveur
        ..repondra(_reponsePermis())
        ..repondra(_reponseOrdinateur());

      await assistant.demander('je veux passer le permis', contexte());
      await assistant.demander(PocAssistantTextes.demandeBilan, contexte());
      await assistant.demander("et j'ai pas d'ordi", contexte());

      expect([for (final recu in serveur.recus) recu.message], ['je veux passer le permis', "et j'ai pas d'ordi"]);
      expect(
        [for (final tour in serveur.recus.last.historique) '${tour.role} : ${tour.texte}'],
        ['jeune : je veux passer le permis', 'assistant : $_textePermis'],
      );
      // Bonjour, réponse d'Albert, point sur le plan, réponse d'Albert.
      expect([for (final reponse in reponses()) reponse.parAlbert], [false, true, false, true]);
      expect(reponses()[2].pieces.whereType<PocAssistantPieceProgression>(), isNotEmpty);
    });

    test('au plus huit messages de contexte', () async {
      for (var i = 1; i <= 6; i++) {
        serveur.repondra(_reponseSansCarte('precision', 'Réponse $i'));
        await assistant.demander('Question $i', contexte());
      }

      final contexteEnvoye = serveur.recus.last.historique;
      expect(contexteEnvoye, hasLength(8));
      expect(contexteEnvoye.first.texte, 'Question 2');
      expect(contexteEnvoye.last.texte, 'Réponse 5');
    });

    test(
      'les points clés, les sources et « Pour aller plus loin » viennent du serveur ; l’app n’en ajoute pas',
      () async {
        assistant.ouvrir(contexte());
        serveur
          ..repondra(_reponsePermisComplete())
          ..repondra(_reponsePermis());

        await assistant.demander('je veux passer le permis', contexte());

        final reponse = reponses().last;
        expect(reponse.points, [_pointPermis]);
        // Les lignes du référentiel qu'Albert a reçues pour répondre, telles que le serveur les nomme.
        expect(reponse.sources, ['Mes aides France travail', 'Permis à 1 euro']);
        expect(assistant.titreChoix, PocAssistantTextes.pourAllerPlusLoin);
        expect(libelles(), _suitesPermis);

        // Toucher une suite l'envoie comme une demande du jeune.
        await assistant.choisir(assistant.choix.first, contexte());

        expect(serveur.recus.last.message, _suitesPermis.first);
        // Cette fois le serveur ne dit pas ce qu'il a regardé : aucune source ne s'affiche, même sous des cartes.
        expect(services(reponses().last), isNotEmpty);
        expect(reponses().last.sources, isEmpty);
        expect(reponses().last.points, isEmpty);
        expect(assistant.choix, isEmpty);
      },
    );

    test(
      'sous sa première réponse avec des cartes, Lumo propose ses rappels ; les suites attendent la suivante',
      () async {
        // Ici, le jeune n'a pas encore activé les rappels.
        assistant.reglerRappelsAccueil(false);
        assistant.ouvrir(contexte());
        serveur
          ..repondra(_reponsePermisComplete())
          ..repondra({
            ..._reponseOrdinateur(),
            'suites': ['Et pour une connexion internet ?'],
          });

        await assistant.demander('je veux passer le permis', contexte());

        final proposition = reponses().last;
        expect(proposition.texte, PocAssistantTextes.rappelsProposition);
        expect(proposition.pieces.single, isA<PocAssistantPieceRappels>());
        expect(proposition.parAlbert, isFalse);
        expect(assistant.choix, isEmpty);
        // La proposition est écrite dans l'app : rien de plus n'est parti au serveur.
        expect(serveur.recus, hasLength(1));

        await assistant.demander("et j'ai pas d'ordi", contexte());

        // Une seule fois : sous la réponse suivante, les suites d'Albert. La proposition ne sert pas de contexte.
        expect(reponses().last.texte, _texteOrdinateur);
        expect(libelles(), ['Et pour une connexion internet ?']);
        expect(contexteEnvoye(), ['jeune : je veux passer le permis', 'assistant : $_textePermis']);
      },
    );

    test('une réponse d’Albert sans carte ne déclenche pas la proposition de rappels', () async {
      assistant.reglerRappelsAccueil(false);
      serveur.repondra(_reponseSansCarte('precision', 'Tu cherches plutôt un emploi ou une formation ?'));

      await assistant.demander('je sais pas quoi faire', contexte());

      expect(reponses().last.texte, 'Tu cherches plutôt un emploi ou une formation ?');
    });

    test('des mots de détresse ne quittent pas le téléphone : le message de sécurité s’affiche', () async {
      await assistant.demander("J'en peux plus, j'ai envie d'en finir", contexte());

      expect(serveur.recus, isEmpty);
      expect(assistant.fil.whereType<PocAssistantMessageSecurite>(), hasLength(1));
      expect(reponsesDAlbert(), isEmpty);
    });

    test(
      'une détresse vue par le serveur : le message de sécurité de l’app, et rien n’est gardé en contexte',
      () async {
        serveur
          ..repondra(_reponseSansCarte('detresse', 'Ce que tu vis est important.'))
          ..repondra(_reponseSansCarte('precision', 'Dis-m’en plus.'));

        await assistant.demander('mon copain me frappe', contexte());

        expect(assistant.fil.whereType<PocAssistantMessageSecurite>(), hasLength(1));
        expect(reponsesDAlbert(), isEmpty);
        expect([for (final reponse in reponses()) reponse.texte], isNot(contains('Ce que tu vis est important.')));

        await assistant.demander('je cherche un logement', contexte());

        expect(serveur.recus.last.historique, isEmpty);
      },
    );

    test('rien trouvé : écrire au conseiller, ou poser une autre question', () async {
      serveur.repondra(_reponseSansCarte('rien_trouve', "Je n'ai rien trouvé dans mes services pour ça."));

      await assistant.demander('je veux adopter un chat', contexte());

      // Albert écrit des apostrophes droites ; à l'écran, ce sont celles de l'app.
      expect(reponses().last.texte, 'Je n’ai rien trouvé dans mes services pour ça.');
      expect(libelles(), [PocAssistantTextes.ecrireConseiller, PocAssistantTextes.autreQuestion]);
    });

    test('hors sujet : trois idées tirées du plan ; un bonjour : toutes', () async {
      serveur
        ..repondra(_reponseSansCarte('hors_sujet', "Je ne peux pas t'aider pour tes devoirs."))
        ..repondra(_reponseSansCarte('salutation', 'Bonjour ! Dis-moi ce que tu cherches.'));

      await assistant.demander('tu peux faire mon exo de maths ?', contexte());

      expect(libelles(), [
        PocAssistantTextes.demandePermis,
        PocAssistantTextes.demandeMetier,
        PocAssistantTextes.demandeBenevolat,
      ]);

      await assistant.demander('wesh', contexte());

      expect(libelles(), hasLength(5));
      expect(libelles().last, PocAssistantTextes.demandeBilan);
    });

    test(
      'une recherche d’offres : la carte de la recherche, puis les cartes d’Albert ; aucune offre inventée',
      () async {
        serveur.repondra(
          _reponseRecherche(
            'offres_emploi',
            motsCles: 'serveur',
            cartes: [
              {
                'id': 'p-179',
                'libelle': 'Je consulte les offres avec le filtre saisonnier',
                'type': 'NAVIGATION',
                'ecranApp': 'OFFRES_EMPLOI',
                'theme': 'EMPLOI',
                'titreObjectif': 'Trouver un emploi',
              },
            ],
          ),
        );

        await assistant.demander('montre moi des offres de serveur', contexte());

        final pieces = reponses().last.pieces;
        final recherche = (pieces.first as PocAssistantPieceRecherche).recherche;
        expect(recherche.type, PocAssistantTypeRecherche.offresEmploi);
        expect(recherche.type.ecran, ActionPlanScreen.offresEmploi);
        expect(recherche.motsCles, 'serveur');
        expect(recherche.commune, 'Lille');
        expect(services(reponses().last), ['albert-p-179']);
        expect(pieces.whereType<PocAssistantPieceOffres>(), isEmpty);
        expect(pieces.whereType<PocAssistantPieceEvenement>(), isEmpty);
      },
    );

    test('des job dating à Lille : deux événements de la démo, les plus proches d’abord, puis la carte', () async {
      serveur.repondra(_reponseRecherche('evenements'));

      await assistant.demander('y a des job dating près de chez moi ?', contexte());

      final reponse = reponses().last;
      // Deux job dating autour de Lille, dans l'ordre des dates (dans 3 jours à Seclin, dans 4 jours à Lille).
      expect(evenements(reponse), ['poc-ev-15', 'poc-ev-01']);
      expect(reponse.pieces.last, isA<PocAssistantPieceRecherche>());
    });

    test('les mots de la recherche comptent : un atelier CV près de chez lui, puis un en ligne', () async {
      serveur.repondra(_reponseRecherche('evenements', motsCles: 'atelier CV'));

      await assistant.demander('je voudrais de l’aide pour mon CV', contexte());

      expect(evenements(reponses().last), ['poc-ev-03', 'poc-ev-35']);
    });

    test('ailleurs qu’à Lille, ou sans événement qui colle : la carte de la recherche seule', () async {
      serveur
        ..repondra(_reponseRecherche('evenements', commune: 'Roubaix'))
        ..repondra(_reponseRecherche('evenements', motsCles: 'astronomie'));

      await assistant.demander('des événements à Roubaix ?', contexte());

      expect(evenements(reponses().last), isEmpty);
      expect(reponses().last.pieces.single, isA<PocAssistantPieceRecherche>());

      await assistant.demander('un événement sur l’astronomie ?', contexte());

      expect(evenements(reponses().last), isEmpty);
    });

    test('le serveur ne répond pas : le message reste « non envoyé », « Réessayer » le renvoie', () async {
      assistant.ouvrir(contexte());
      serveur
        ..tomberaEnPanne()
        ..repondra(_reponsePermis());

      await assistant.demander('je veux passer le permis', contexte());

      final jeune = assistant.fil.whereType<PocAssistantMessageJeune>().single;
      final panne = assistant.fil.whereType<PocAssistantPanne>().single;
      expect(jeune.nonEnvoye, isTrue);
      expect(panne.demande, 'je veux passer le permis');
      expect(assistant.fil.indexOf(panne), assistant.fil.indexOf(jeune) + 1);
      expect(assistant.recherche, isFalse);
      expect(reponsesDAlbert(), isEmpty);

      await assistant.reessayer(panne, contexte());

      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      expect(assistant.fil.whereType<PocAssistantMessageJeune>().single.nonEnvoye, isFalse);
      expect(reponsesDAlbert().single.texte, _textePermis);
      // La demande restée sans réponse n'a rien laissé dans le contexte.
      expect(serveur.recus, hasLength(2));
      expect(serveur.recus.last.historique, isEmpty);
    });

    test('une action déclarée pendant l’attente : l’alerte reste sous le message sans réponse', () async {
      assistant.ouvrir(contexte());
      serveur
        ..attente = Completer<void>()
        ..tomberaEnPanne();

      final envoi = assistant.demander('je veux passer le permis', contexte());
      await Future<void>.delayed(Duration.zero);
      expect(assistant.recherche, isTrue);
      assistant.serviceAjoute();
      serveur.attente!.complete();
      await envoi;

      final jeune = assistant.fil.whereType<PocAssistantMessageJeune>().single;
      final panne = assistant.fil.whereType<PocAssistantPanne>().single;
      expect(assistant.fil.indexOf(panne), assistant.fil.indexOf(jeune) + 1);
      expect(assistant.fil.last, isA<PocAssistantMessageIa>());
    });

    test('la conversation effacée pendant l’attente : la réponse tardive est ignorée', () async {
      assistant.ouvrir(contexte());
      serveur
        ..attente = Completer<void>()
        ..repondra(_reponsePermis());

      final envoi = assistant.demander('je veux passer le permis', contexte());
      await Future<void>.delayed(Duration.zero);
      expect(assistant.recherche, isTrue);
      assistant.effacer();
      serveur.attente!.complete();
      await envoi;

      expect(assistant.fil, isEmpty);
      expect(assistant.recherche, isFalse);
    });

    test('pendant l’attente, une seconde demande n’est pas envoyée', () async {
      serveur
        ..attente = Completer<void>()
        ..repondra(_reponsePermis());

      final envoi = assistant.demander('je veux passer le permis', contexte());
      await Future<void>.delayed(Duration.zero);
      await assistant.demander('et le code ?', contexte());
      serveur.attente!.complete();
      await envoi;

      expect(serveur.recus, hasLength(1));
      expect(assistant.fil.whereType<PocAssistantMessageJeune>(), hasLength(1));
    });

    test('le réglage coupe l’essai : les réponses de la démo reviennent, et une ligne le dit', () async {
      assistant.ouvrir(contexte());

      assistant.reglerAlbert(false);

      expect(assistant.albertDisponible, isTrue);
      expect(assistant.albertActif, isFalse);
      expect(assistant.fil.whereType<PocAssistantLigneSysteme>().last.texte, PocAssistantTextes.albertCoupe);

      await assistant.demander(PocAssistantTextes.demandePermis, contexte());

      expect(serveur.recus, isEmpty);
      expect(reponses().last.parAlbert, isFalse);
      expect(reponses().last.texte, '${PocAssistantTextes.introPermis} ${PocAssistantTextes.actionsDuPlan(2)}');

      assistant.reglerAlbert(true);

      expect(assistant.albertActif, isTrue);
      expect(assistant.fil.whereType<PocAssistantLigneSysteme>().last.texte, PocAssistantTextes.albertActive);
    });

    test('une nouvelle entrée en démo remet l’essai en marche, sans contexte', () async {
      serveur
        ..repondra(_reponsePermis())
        ..repondra(_reponseOrdinateur());
      await assistant.demander('je veux passer le permis', contexte());
      assistant.reglerAlbert(false);

      assistant.demarrerDemo();

      expect(assistant.albertActif, isTrue);
      await assistant.demander("j'ai pas d'ordi", contexte());
      expect(serveur.recus.last.historique, isEmpty);
    });

    test('« Simuler une panne » passe avant l’envoi', () async {
      assistant.simulerPanne(true);

      await assistant.demander('je veux passer le permis', contexte());

      expect(serveur.recus, isEmpty);
      expect(assistant.fil.whereType<PocAssistantPanne>(), hasLength(1));
    });
  });

  group('la relance d’une candidature, rédigée par Albert', () {
    const candidature = pocAssistantCandidatureDeDemo;

    /// Le lendemain, le jeune ouvre Lumo sur le rappel de sa candidature restée sans réponse.
    void ouvrirSurLeRappel() {
      assistant.ouvrir(contexte());
      expect(assistant.passerAuLendemain(contexte()), isTrue);
      assistant.ouvrir(contexte());
    }

    /// La réponse qui porte le message de relance, et ce message.
    PocAssistantMessageIa reponseDeRelance() {
      return reponses().singleWhere((reponse) => reponse.pieces.any((piece) => piece is PocAssistantPieceRelance));
    }

    PocAssistantPieceRelance relance() => reponseDeRelance().pieces.whereType<PocAssistantPieceRelance>().single;

    test('« Oui, prépare un message » : le serveur reçoit le poste, l’entreprise et le nombre de jours', () async {
      ouvrirSurLeRappel();
      serveur.rendraLaRelance(_relance());

      await assistant.choisir(leChoix(PocAssistantGeste.preparerRelance), contexte());

      final recue = serveur.relances.single;
      expect(recue.poste, candidature.poste);
      expect(recue.entreprise, candidature.entreprise);
      expect(recue.jours, candidature.jours);
      // Le profil est celui de toutes les demandes : ni prénom, ni identifiant.
      expect(serveur.profilsDeRelance.single, profil);
      // Ni le rappel ni la relance ne passent par la conversation avec Albert.
      expect(serveur.recus, isEmpty);

      expect(reponseDeRelance().texte, PocAssistantTextes.relanceIntro);
      expect(reponseDeRelance().parAlbert, isTrue);
      expect(relance().message, _messageDeRelance);
      expect(relance().conseils, _conseilsDeRelance);
      expect(assistant.candidatureARelancer, isNull);
      // Puis le second rappel du jour, écrit dans l'app : les nouvelles offres.
      expect(reponses().last.texte, PocAssistantTextes.rappelOffres);
      expect(reponses().last.parAlbert, isFalse);
    });

    test('pendant qu’Albert écrit, la bulle d’attente dit « Je prépare ton message. »', () async {
      ouvrirSurLeRappel();
      serveur
        ..attente = Completer<void>()
        ..rendraLaRelance(_relance());

      final envoi = assistant.choisir(leChoix(PocAssistantGeste.preparerRelance), contexte());
      await Future<void>.delayed(Duration.zero);

      expect(assistant.recherche, isTrue);
      expect(assistant.texteRecherche, PocAssistantTextes.relancePreparation);

      serveur.attente!.complete();
      await envoi;

      expect(assistant.recherche, isFalse);
      expect(assistant.texteRecherche, PocAssistantTextes.recherche);
    });

    test('Albert ne répond pas : le message écrit à l’avance le remplace, sans alerte', () async {
      ouvrirSurLeRappel();
      serveur.tomberaEnPanne();

      await assistant.choisir(leChoix(PocAssistantGeste.preparerRelance), contexte());

      expect(serveur.relances, hasLength(1));
      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      expect(reponseDeRelance().parAlbert, isFalse);
      expect(
        relance().message,
        PocAssistantTextes.relanceMessage(candidature.poste, candidature.entreprise, candidature.jours),
      );
      expect(relance().conseils, PocAssistantTextes.relanceConseil);
      expect(assistant.candidatureARelancer, isNull);
    });

    test('l’essai coupé : rien ne part, le message est celui de la démo', () async {
      ouvrirSurLeRappel();
      assistant.reglerAlbert(false);

      await assistant.choisir(leChoix(PocAssistantGeste.preparerRelance), contexte());

      expect(serveur.relances, isEmpty);
      expect(reponseDeRelance().parAlbert, isFalse);
      expect(
        relance().message,
        PocAssistantTextes.relanceMessage(candidature.poste, candidature.entreprise, candidature.jours),
      );
    });

    test('la conversation effacée pendant l’attente : la relance tardive est ignorée', () async {
      ouvrirSurLeRappel();
      serveur
        ..attente = Completer<void>()
        ..rendraLaRelance(_relance());

      final envoi = assistant.choisir(leChoix(PocAssistantGeste.preparerRelance), contexte());
      await Future<void>.delayed(Duration.zero);
      assistant.effacer();
      serveur.attente!.complete();
      await envoi;

      expect(assistant.fil, isEmpty);
      expect(assistant.recherche, isFalse);
      // Le jeune n'a pas vu le message : sa candidature reste à relancer.
      expect(assistant.candidatureARelancer, isNotNull);
    });
  });

  group('l’avis sur un CV envoyé en photo', () {
    test('au bonjour, l’assistant propose aussi l’avis sur le CV et l’entraînement à un entretien', () {
      assistant.ouvrir(contexte());

      // Les questions du bonjour restent celles de Lumo ; les deux propositions s'ajoutent en dessous, en tags.
      expect(assistant.titreChoix, PocAssistantTextes.parQuoiCommencer);
      expect(assistant.presentationChoix, PocAssistantPresentationChoix.options);
      expect(libelles().last, PocAssistantTextes.demandeBilan);
      expect(libellesEnPlus(), [PocAssistantTextes.cvChoix, PocAssistantTextes.entretienChoix]);
      expect(
        [for (final choix in assistant.choixEnPlus) choix.geste],
        [PocAssistantGeste.avisCv, PocAssistantGeste.entretien],
      );

      // Ces deux propositions n'existent qu'avec Albert.
      assistant.reglerAlbert(false);

      expect(libelles().last, PocAssistantTextes.demandeBilan);
      expect(libellesEnPlus(), isEmpty);
    });

    test('au retour du jeune, « Pose ta question » garde ces deux propositions, et deux questions de plus', () {
      assistant.ouvrir(contexte());
      assistant.effacer();

      assistant.ouvrir(contexte());

      expect(assistant.presentationChoix, PocAssistantPresentationChoix.poseTaQuestion);
      // Avec Albert, Lumo sait répondre aux quatre questions de la maquette.
      expect(libelles(), [
        PocAssistantTextes.questionAlternance,
        PocAssistantTextes.questionPermis,
        PocAssistantTextes.questionCariste,
        PocAssistantTextes.questionJobDating,
      ]);
      expect(libellesEnPlus(), [PocAssistantTextes.cvChoix, PocAssistantTextes.entretienChoix]);

      assistant.reglerAlbert(false);

      expect(libellesEnPlus(), isEmpty);
    });

    test('le jeune parle de son CV ou d’un entretien : l’assistant propose les deux', () async {
      serveur.repondra(_reponseSansCarte('cv_entretien', 'Prépare des exemples concrets de tes expériences.'));

      await assistant.demander('comment préparer un entretien ?', contexte());

      expect(libelles(), [PocAssistantTextes.cvChoix, PocAssistantTextes.entretienChoix]);
      expect(
        [for (final choix in assistant.choix) choix.geste],
        [PocAssistantGeste.avisCv, PocAssistantGeste.entretien],
      );
    });

    test('la photo part avec le profil, et rien d’autre ; l’avis arrive avec ses conseils et ses cartes', () async {
      assistant.ouvrir(contexte());
      serveur.rendraLAvis(_avisCv());

      await assistant.envoyerCv(_photoDeCv, contexte());

      final recue = serveur.photos.single;
      expect(recue.profil, profil);
      expect(recue.image, _photoDeCv);
      expect(serveur.recus, isEmpty);
      expect(serveur.etapes, isEmpty);

      expect(assistant.fil.whereType<PocAssistantPhotoJeune>().single.nonEnvoye, isFalse);
      // Envoyer une photo n'écrit aucun message à la place du jeune.
      expect(assistant.fil.whereType<PocAssistantMessageJeune>(), isEmpty);
      final reponse = reponses().last;
      expect(reponse.parAlbert, isTrue);
      expect(reponse.texte, _pointFort);
      final avis = reponse.pieces.whereType<PocAssistantPieceAvisCv>().single;
      expect([for (final conseil in avis.conseils) conseil.quoi], _conseilsCv);
      expect([for (final conseil in avis.conseils) conseil.exemple], [..._exemplesCv, null]);
      expect(avis.question, _questionCv);
      expect(avis.finNonLue, isFalse);
      // Les deux lignes du référentiel ne sont pas dans le plan : le jeune peut les y ajouter, sous « Trouver un emploi ».
      expect(services(reponse), ['albert-g-105', 'albert-g-107']);
      final service = reponse.pieces.whereType<PocAssistantPieceService>().first.service;
      expect(service.theme, 'EMPLOI');
      expect(service.titreObjectif, 'Trouver un emploi');
      // L'avis vient de la photo, pas du référentiel : ces deux cartes ne sont pas affichées comme des sources.
      expect(reponse.sources, isEmpty);
      expect(libelles(), [PocAssistantTextes.cvAutrePhoto, PocAssistantTextes.entretienChoix]);
      expect(assistant.recherche, isFalse);
      expect(assistant.texteRecherche, PocAssistantTextes.recherche);
    });

    test('après un avis, le contexte gardé est une phrase fixe et les conseils d’Albert : jamais le CV', () async {
      serveur
        ..rendraLAvis(_avisCv())
        ..repondra(_reponseSansCarte('precision', 'Dis-m’en plus.'));
      await assistant.envoyerCv(_photoDeCv, contexte());

      await assistant.demander('et pour ma lettre de motivation ?', contexte());

      expect(contexteEnvoye(), [
        'jeune : ${PocAssistantTextes.cvPourAlbert}',
        'assistant : $_pointFort ${_conseilsCv.join(' ')}',
      ]);
    });

    test('pendant la lecture, la bulle dit « Je lis ton CV… » ; une autre photo ou une demande attend', () async {
      serveur
        ..attente = Completer<void>()
        ..rendraLAvis(_avisCv());

      final envoi = assistant.envoyerCv(_photoDeCv, contexte());
      await Future<void>.delayed(Duration.zero);

      expect(assistant.recherche, isTrue);
      expect(assistant.texteRecherche, PocAssistantTextes.cvLecture);
      expect(assistant.choix, isEmpty);

      await assistant.envoyerCv(_photoDeCv, contexte());
      await assistant.demander('tu en penses quoi ?', contexte());
      serveur.attente!.complete();
      await envoi;

      expect(serveur.photos, hasLength(1));
      expect(serveur.recus, isEmpty);
      expect(assistant.fil.whereType<PocAssistantPhotoJeune>(), hasLength(1));
      expect(assistant.fil.whereType<PocAssistantMessageJeune>(), isEmpty);
      expect(reponsesDAlbert().single.texte, _pointFort);
    });

    test('une image qui n’est pas un CV : la phrase du serveur, et « Envoyer une autre photo »', () async {
      serveur
        ..rendraLAvis(_avisSansCv())
        ..repondra(_reponseSansCarte('precision', 'Dis-m’en plus.'));

      await assistant.envoyerCv(_photoDeCv, contexte());

      final reponse = reponses().last;
      expect(reponse.texte, _imageSansCv);
      expect(reponse.parAlbert, isFalse);
      expect(reponse.pieces, isEmpty);
      expect(libelles(), [PocAssistantTextes.cvAutrePhoto]);
      expect(assistant.choix.single.geste, PocAssistantGeste.avisCv);

      // Rien n'est gardé en contexte.
      await assistant.demander('je cherche un logement', contexte());

      expect(contexteEnvoye(), isEmpty);
    });

    test('le serveur ne répond pas : la photo reste « non envoyée », « Réessayer » la renvoie', () async {
      assistant.ouvrir(contexte());
      serveur
        ..tomberaEnPanne()
        ..rendraLAvis(_avisCv());

      await assistant.envoyerCv(_photoDeCv, contexte());

      final photo = assistant.fil.whereType<PocAssistantPhotoJeune>().single;
      final panne = assistant.fil.whereType<PocAssistantPanne>().single;
      expect(photo.nonEnvoye, isTrue);
      expect(panne.photo, _photoDeCv);
      expect(assistant.fil.indexOf(panne), assistant.fil.indexOf(photo) + 1);
      expect(assistant.recherche, isFalse);
      expect(assistant.texteRecherche, PocAssistantTextes.recherche);
      expect(reponsesDAlbert(), isEmpty);

      await assistant.reessayer(panne, contexte());

      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      expect(assistant.fil.whereType<PocAssistantPhotoJeune>().single.nonEnvoye, isFalse);
      expect(reponsesDAlbert().single.texte, _pointFort);
      expect(serveur.photos, hasLength(2));
      expect(serveur.photos.last.image, _photoDeCv);
    });

    test('une image trop lourde ne part pas : l’assistant le dit, et propose d’en envoyer une autre', () async {
      await assistant.envoyerCv(Uint8List(pocAssistantPhotoPoidsMax + 1), contexte());

      expect(serveur.photos, isEmpty);
      expect(assistant.fil.whereType<PocAssistantPhotoJeune>().single.nonEnvoye, isTrue);
      // Renvoyer la même image ne servirait à rien : pas de « Réessayer ».
      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      expect(reponses().last.texte, PocAssistantTextes.cvTropLourd);
      expect(reponses().last.parAlbert, isFalse);
      expect(libelles(), [PocAssistantTextes.cvAutrePhoto]);
      expect(assistant.recherche, isFalse);
    });

    test('essai coupé dans les réglages, ou image vide : rien ne part et rien ne s’affiche', () async {
      assistant.reglerAlbert(false);

      await assistant.envoyerCv(_photoDeCv, contexte());

      assistant.reglerAlbert(true);
      await assistant.envoyerCv(Uint8List(0), contexte());

      expect(serveur.photos, isEmpty);
      expect(assistant.fil.whereType<PocAssistantPhotoJeune>(), isEmpty);
      expect(assistant.recherche, isFalse);
    });

    test('la conversation effacée pendant la lecture : l’avis tardif est ignoré', () async {
      serveur
        ..attente = Completer<void>()
        ..rendraLAvis(_avisCv());

      final envoi = assistant.envoyerCv(_photoDeCv, contexte());
      await Future<void>.delayed(Duration.zero);
      assistant.effacer();
      serveur.attente!.complete();
      await envoi;

      expect(assistant.fil, isEmpty);
      expect(assistant.recherche, isFalse);
      expect(assistant.texteRecherche, PocAssistantTextes.recherche);
    });

    test('« Simuler une panne » passe avant l’envoi de la photo ; « Réessayer » l’envoie', () async {
      serveur.rendraLAvis(_avisCv());
      assistant.simulerPanne(true);

      await assistant.envoyerCv(_photoDeCv, contexte());

      expect(serveur.photos, isEmpty);
      expect(assistant.fil.whereType<PocAssistantPhotoJeune>().single.nonEnvoye, isTrue);

      await assistant.reessayer(assistant.fil.whereType<PocAssistantPanne>().single, contexte());

      expect(serveur.photos.single.image, _photoDeCv);
      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      expect(reponsesDAlbert().single.texte, _pointFort);
    });

    test('la photo restée sans réponse ne repart pas si l’essai a été coupé entre-temps', () async {
      serveur.tomberaEnPanne();
      await assistant.envoyerCv(_photoDeCv, contexte());
      final panne = assistant.fil.whereType<PocAssistantPanne>().single;
      assistant.reglerAlbert(false);

      await assistant.reessayer(panne, contexte());

      expect(serveur.photos, hasLength(1));
      expect(assistant.fil, contains(panne));
    });
  });

  group('l’entraînement à un entretien', () {
    test('« M’entraîner à un entretien » : l’assistant demande le poste, sans rien envoyer', () async {
      assistant.ouvrir(contexte());

      await assistant.choisir(
        leChoix(PocAssistantGeste.entretien),
        contexte(),
      );

      expect(assistant.entretienEnCours, isTrue);
      expect(assistant.fil.whereType<PocAssistantMessageJeune>().single.texte, PocAssistantTextes.entretienChoix);
      expect(reponses().last.texte, PocAssistantTextes.entretienPoste);
      expect(reponses().last.parAlbert, isFalse);
      expect(libelles(), [PocAssistantTextes.entretienArreter]);
      expect(serveur.etapes, isEmpty);
      expect(serveur.recus, isEmpty);
    });

    test('le poste, puis quatre réponses : chaque étape renvoie tout l’entretien ; à la fin, le bilan', () async {
      prevoirLEntretien(5);
      assistant.ouvrir(contexte());
      await assistant.choisir(
        leChoix(PocAssistantGeste.entretien),
        contexte(),
      );

      await assistant.demander('  vendeur en   magasin de sport ', contexte());

      // Le poste part avec le profil, et rien d'autre.
      expect(serveur.etapes.single.profil, profil);
      expect(serveur.etapes.single.poste, _poste);
      expect(serveur.etapes.single.echanges, isEmpty);
      // La première question est fixe : elle n'est pas signée Albert.
      expect(reponses().last.texte, PocAssistantTextes.entretienDebut(_poste));
      expect(reponses().last.parAlbert, isFalse);
      expect((questionPosee().numero, questionPosee().sur, questionPosee().texte), (1, 4, _questions[0]));
      expect(libelles(), [PocAssistantTextes.entretienArreter]);

      await assistant.demander('J’ai 21 ans et j’aime le sport.', contexte());

      expect(serveur.etapes.last.fil, ['${_questions[0]} → J’ai 21 ans et j’aime le sport.']);
      // Le retour sur la réponse est rédigé par Albert ; la question suivante le suit.
      expect(reponses().last.texte, _retours[0]);
      expect(reponses().last.parAlbert, isTrue);
      expect((questionPosee().numero, questionPosee().texte), (2, _questions[1]));

      await assistant.demander('Réponse 2', contexte());
      await assistant.demander('Réponse 3', contexte());

      expect(assistant.entretienEnCours, isTrue);
      expect((questionPosee().numero, questionPosee().texte), (4, _questions[3]));

      await assistant.demander('Réponse 4', contexte());

      expect(serveur.etapes, hasLength(5));
      expect({for (final etape in serveur.etapes) etape.poste}, {_poste});
      expect(serveur.etapes.last.fil, [
        '${_questions[0]} → J’ai 21 ans et j’aime le sport.',
        '${_questions[1]} → Réponse 2',
        '${_questions[2]} → Réponse 3',
        '${_questions[3]} → Réponse 4',
      ]);
      expect(assistant.entretienEnCours, isFalse);
      final reponse = reponses().last;
      expect(reponse.texte, _retours[3]);
      expect(reponse.parAlbert, isTrue);
      final bilan = reponse.pieces.whereType<PocAssistantPieceBilanEntretien>().single.bilan;
      expect(bilan.pointsForts, _pointsForts);
      expect(bilan.aTravailler, _aTravailler);
      expect(bilan.encouragement, _encouragement);
      expect(reponse.pieces.whereType<PocAssistantPieceQuestion>(), isEmpty);
      expect(services(reponse), ['albert-g-111', 'albert-g-112']);
      // Le bilan vient des réponses du jeune : ces deux cartes ne sont pas affichées comme des sources.
      expect(reponse.sources, isEmpty);
      expect(libelles(), [PocAssistantTextes.cvChoix, PocAssistantTextes.entretienChoix]);
      // Pendant l'entretien, aucun message n'est parti comme une demande à l'assistant.
      expect(serveur.recus, isEmpty);
    });

    test('après le bilan, le contexte gardé est une phrase fixe et les conseils d’Albert', () async {
      prevoirLEntretien(5);
      serveur.repondra(_reponseSansCarte('precision', 'Dis-m’en plus.'));
      await passerLEntretien(reponses: 4);

      await assistant.demander('et comment je m’habille ?', contexte());

      expect(serveur.recus.single.message, 'et comment je m’habille ?');
      expect(contexteEnvoye(), [
        'jeune : ${PocAssistantTextes.entretienPourAlbert(_poste)}',
        'assistant : ${_retours[3]} $_pointsForts $_aTravailler',
      ]);
    });

    test('la bulle d’attente dit ce que fait l’assistant ; pendant l’attente, rien d’autre ne part', () async {
      assistant.ouvrir(contexte());
      await assistant.choisir(
        leChoix(PocAssistantGeste.entretien),
        contexte(),
      );
      serveur
        ..attente = Completer<void>()
        ..rendraLEtape(_etape(1));

      final poste = assistant.demander(_poste, contexte());
      await Future<void>.delayed(Duration.zero);

      expect(assistant.recherche, isTrue);
      expect(assistant.texteRecherche, PocAssistantTextes.entretienPreparation);

      serveur.attente!.complete();
      await poste;

      expect(assistant.texteRecherche, PocAssistantTextes.recherche);

      serveur
        ..attente = Completer<void>()
        ..rendraLEtape(_etape(2));
      final reponse = assistant.demander('Réponse 1', contexte());
      await Future<void>.delayed(Duration.zero);

      expect(assistant.texteRecherche, PocAssistantTextes.entretienLecture);

      await assistant.demander('Une seconde réponse', contexte());
      await assistant.envoyerCv(_photoDeCv, contexte());
      serveur.attente!.complete();
      await reponse;

      expect(serveur.etapes, hasLength(2));
      expect(serveur.etapes.last.fil, ['${_questions[0]} → Réponse 1']);
      expect(serveur.photos, isEmpty);
      expect(questionPosee().numero, 2);
    });

    test('pendant un entretien, une photo de CV ne part pas', () async {
      prevoirLEntretien(1);
      await passerLEntretien();

      await assistant.envoyerCv(_photoDeCv, contexte());

      expect(serveur.photos, isEmpty);
      expect(assistant.fil.whereType<PocAssistantPhotoJeune>(), isEmpty);
      expect(assistant.entretienEnCours, isTrue);
    });

    test('pendant un entretien, « Où j’en suis ? » est une réponse au recruteur, pas une demande', () async {
      prevoirLEntretien(2);
      await passerLEntretien();

      await assistant.demander(PocAssistantTextes.demandeBilan, contexte());

      expect(serveur.etapes.last.fil, ['${_questions[0]} → ${PocAssistantTextes.demandeBilan}']);
      expect(reponses().last.pieces.whereType<PocAssistantPieceProgression>(), isEmpty);
    });

    test(
      'un poste d’une lettre : l’assistant le redemande, sans rien envoyer ; un poste trop long est coupé',
      () async {
        assistant.ouvrir(contexte());
        await assistant.choisir(
          leChoix(PocAssistantGeste.entretien),
          contexte(),
        );

        await assistant.demander('?', contexte());

        expect(serveur.etapes, isEmpty);
        expect(reponses().last.texte, PocAssistantTextes.entretienPosteVide);
        expect(assistant.entretienEnCours, isTrue);
        expect(libelles(), [PocAssistantTextes.entretienArreter]);

        serveur.rendraLEtape(_etape(1));
        await assistant.demander('serveuse ' * 20, contexte());

        expect(serveur.etapes.single.poste, ('serveuse ' * 9).trim());
        expect(serveur.etapes.single.poste, hasLength(80));
        expect(questionPosee().numero, 1);
      },
    );

    test('des mots de détresse arrêtent l’entretien : le message de sécurité, et rien ne part', () async {
      prevoirLEntretien(1);
      await passerLEntretien();

      await assistant.demander("J'en peux plus, j'ai envie d'en finir", contexte());

      expect(serveur.etapes, hasLength(1));
      expect(assistant.fil.whereType<PocAssistantMessageSecurite>(), hasLength(1));
      expect(assistant.entretienEnCours, isFalse);
      expect(assistant.choix, isEmpty);
    });

    test('une détresse vue par le serveur : le message de sécurité de l’app, et l’entretien s’arrête', () async {
      serveur
        ..rendraLEtape(_etape(1))
        ..rendraLEtape(_reponseSansCarte('detresse', 'Ce que tu vis est important.'))
        ..repondra(_reponseSansCarte('precision', 'Dis-m’en plus.'));

      await passerLEntretien(reponses: 1);

      expect(assistant.fil.whereType<PocAssistantMessageSecurite>(), hasLength(1));
      expect(assistant.entretienEnCours, isFalse);
      expect([for (final reponse in reponses()) reponse.texte], isNot(contains('Ce que tu vis est important.')));

      // Rien n'est gardé en contexte, et le message suivant est de nouveau une demande à l'assistant.
      await assistant.demander('je cherche un logement', contexte());

      expect(serveur.etapes, hasLength(2));
      expect(contexteEnvoye(), isEmpty);
    });

    test('le serveur ne répond pas : la réponse reste « non envoyée », l’entretien attend au même endroit', () async {
      serveur
        ..rendraLEtape(_etape(1))
        ..tomberaEnPanne()
        ..rendraLEtape(_etape(2));
      await passerLEntretien();

      await assistant.demander('Réponse 1', contexte());

      final jeune = assistant.fil.whereType<PocAssistantMessageJeune>().last;
      final panne = assistant.fil.whereType<PocAssistantPanne>().single;
      expect(jeune.texte, 'Réponse 1');
      expect(jeune.nonEnvoye, isTrue);
      expect(panne.demande, 'Réponse 1');
      expect(panne.photo, isNull);
      expect(assistant.fil.indexOf(panne), assistant.fil.indexOf(jeune) + 1);
      expect(assistant.entretienEnCours, isTrue);
      expect(libelles(), [PocAssistantTextes.entretienArreter]);

      await assistant.reessayer(panne, contexte());

      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      // La même réponse à la même question : rien n'a été perdu, ni compté deux fois.
      expect(serveur.etapes, hasLength(3));
      expect(serveur.etapes[1].fil, ['${_questions[0]} → Réponse 1']);
      expect(serveur.etapes[2].fil, ['${_questions[0]} → Réponse 1']);
      expect(questionPosee().numero, 2);
      expect(serveur.recus, isEmpty);
    });

    test('le poste resté sans réponse repart aussi', () async {
      serveur
        ..tomberaEnPanne()
        ..rendraLEtape(_etape(1));
      await passerLEntretien();

      final panne = assistant.fil.whereType<PocAssistantPanne>().single;
      expect(panne.demande, _poste);
      expect(assistant.entretienEnCours, isTrue);

      await assistant.reessayer(panne, contexte());

      expect(serveur.etapes, hasLength(2));
      expect(serveur.etapes.last.poste, _poste);
      expect(serveur.etapes.last.echanges, isEmpty);
      expect(questionPosee().numero, 1);
    });

    test('« Arrêter l’entretien » : l’assistant le dit, et propose de nouveau le CV et l’entretien', () async {
      prevoirLEntretien(1);
      serveur.repondra(_reponsePermis());
      await passerLEntretien();

      await assistant.choisir(assistant.choix.single, contexte());

      expect(assistant.entretienEnCours, isFalse);
      expect(assistant.fil.whereType<PocAssistantMessageJeune>().last.texte, PocAssistantTextes.entretienArreter);
      expect(reponses().last.texte, PocAssistantTextes.entretienArrete);
      expect(libelles(), [PocAssistantTextes.cvChoix, PocAssistantTextes.entretienChoix]);

      // Le message suivant est de nouveau une demande à l'assistant ; l'entretien arrêté ne laisse aucun contexte.
      await assistant.demander('je veux passer le permis', contexte());

      expect(serveur.etapes, hasLength(1));
      expect(serveur.recus.single.message, 'je veux passer le permis');
      expect(contexteEnvoye(), isEmpty);
    });

    test('arrêter après une réponse restée sans retour : l’alerte disparaît avec l’entretien', () async {
      serveur
        ..rendraLEtape(_etape(1))
        ..tomberaEnPanne();
      await passerLEntretien(reponses: 1);
      expect(assistant.fil.whereType<PocAssistantPanne>(), hasLength(1));

      await assistant.choisir(assistant.choix.single, contexte());

      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      expect(assistant.entretienEnCours, isFalse);
    });

    test('le réglage coupe l’essai pendant un entretien : il s’arrête, les réponses de la démo reviennent', () async {
      prevoirLEntretien(1);
      await passerLEntretien();

      assistant.reglerAlbert(false);

      expect(assistant.entretienEnCours, isFalse);
      expect(assistant.choix, isEmpty);

      await assistant.demander(PocAssistantTextes.demandePermis, contexte());

      expect(serveur.etapes, hasLength(1));
      expect(serveur.recus, isEmpty);
      expect(reponses().last.parAlbert, isFalse);
      expect(reponses().last.texte, '${PocAssistantTextes.introPermis} ${PocAssistantTextes.actionsDuPlan(2)}');
    });

    test('l’essai coupé pendant l’attente d’un retour : la question tardive est ignorée', () async {
      prevoirLEntretien(1);
      await passerLEntretien();
      serveur
        ..attente = Completer<void>()
        ..rendraLEtape(_etape(2));

      final envoi = assistant.demander('Réponse 1', contexte());
      await Future<void>.delayed(Duration.zero);
      assistant.reglerAlbert(false);
      serveur.attente!.complete();
      await envoi;

      expect(assistant.recherche, isFalse);
      expect(assistant.entretienEnCours, isFalse);
      expect(assistant.fil.whereType<PocAssistantPanne>(), isEmpty);
      // La dernière question affichée reste la première.
      expect(questionPosee().numero, 1);
    });

    test('« Simuler une panne » pendant un entretien : l’arrêt reste proposé, « Réessayer » reprend', () async {
      prevoirLEntretien(2);
      await passerLEntretien();
      assistant.simulerPanne(true);

      await assistant.demander('Réponse 1', contexte());

      expect(serveur.etapes, hasLength(1));
      expect(libelles(), [PocAssistantTextes.entretienArreter]);

      await assistant.reessayer(assistant.fil.whereType<PocAssistantPanne>().single, contexte());

      expect(serveur.etapes.last.fil, ['${_questions[0]} → Réponse 1']);
      expect(questionPosee().numero, 2);
    });

    test('effacer la conversation, ou relancer la démo, arrête l’entretien', () async {
      prevoirLEntretien(1);
      await passerLEntretien();

      assistant.effacer();

      expect(assistant.entretienEnCours, isFalse);
      expect(assistant.choix, isEmpty);

      prevoirLEntretien(1);
      await passerLEntretien();
      assistant.demarrerDemo();

      expect(assistant.entretienEnCours, isFalse);
    });
  });

  group('à l’écran', () {
    AppState etat({ActionPlan? avecPlan}) {
      return givenState().loggedInPoleEmploiUser().withDemoMode().copyWith(
        actionPlanState: ActionPlanSuccessState(avecPlan ?? plan),
      );
    }

    /// Un écran de téléphone (390 × 844).
    Future<void> afficher(WidgetTester tester, _Magasin magasin, Widget ecran, {bool pleinePage = false}) {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      return tester.pumpWidget(
        StoreProvider<AppState>(
          store: magasin.store,
          child: MaterialApp(
            scaffoldMessengerKey: snackBarKey,
            home: pleinePage ? ecran : Scaffold(body: ecran),
          ),
        ),
      );
    }

    Future<void> ouvrirLaConversation(WidgetTester tester, _Magasin magasin) async {
      assistant.accepterIntro();
      await afficher(tester, magasin, const PocAssistantConversation());
      await tester.pump();
    }

    Future<void> demander(WidgetTester tester, String demande) async {
      await tester.enterText(find.byType(EditableText), demande);
      await tester.pump();
      await tester.tap(find.byTooltip(PocAssistantTextes.envoyer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump();
      // Le fil finit de redescendre : tant qu'il défile, un appui sur une carte est ignoré.
      await tester.pump(const Duration(milliseconds: 300));
    }

    /// Une étiquette de la carte de recherche : le type d'offres, ou les mots de la recherche.
    Finder critere(String libelle) {
      return find.descendant(
        of: find.byType(LumoCarteRecherche),
        matching: find.byWidgetPredicate((widget) => widget is DsfrTag && widget.label == libelle),
      );
    }

    Future<void> toucher(WidgetTester tester, Finder cible) async {
      await tester.ensureVisible(cible);
      await tester.pump();
      await tester.tap(cible);
      await tester.pump();
    }

    /// Les annonces au lecteur d'écran partent avec un léger retard.
    Future<void> laisserFinir(WidgetTester tester) => tester.pump(const Duration(seconds: 1));

    /// Le plan de la démo, relu pendant un test (voir poc_assistant_ecrans_test.dart).
    Future<ActionPlan> planDeLaDemo(WidgetTester tester) async {
      rootBundle.evict('assets/mode_demo/cej/plan_action.json');
      final json = await tester.runAsync(demo.planJson);
      return ActionPlan.fromApiJson(json!);
    }

    testWidgets('une réponse d’Albert : signée « Lumo » comme les autres, sa carte, et des pouces même sans carte', (
      tester,
    ) async {
      serveur
        ..repondra(_reponseOrdinateur())
        ..repondra(_reponseSansCarte('cv_entretien', 'Prépare des exemples concrets de tes expériences.'));
      await ouvrirLaConversation(tester, _Magasin(etat()));

      // Une ligne du fil dit qui rédige ; le bonjour, lui, est écrit à l'avance et ne se note pas.
      expect(find.text(PocAssistantTextes.albertActive), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.pouceOui), findsNothing);

      await demander(tester, "j'ai pas d'ordi pour faire mes candidatures");

      expect(find.text(_texteOrdinateur), findsOneWidget);
      expect(find.text('Forfait coup de pouce Orange'), findsOneWidget);
      expect(find.text("Je me renseigne sur l'offre coup de pouce internet"), findsOneWidget);
      expect(find.text(PocAssistantTextes.ouvrir), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.pouceOui), findsOneWidget);

      await demander(tester, 'comment préparer un entretien ?');

      expect(find.text('Prépare des exemples concrets de tes expériences.'), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.pouceOui), findsNWidgets(2));
      // Pas de signature à part pour Albert : le bonjour et les deux réponses sont signés « Lumo ».
      expect(find.text(PocAssistantTextes.signature), findsNWidgets(3));
      await laisserFinir(tester);
    });

    testWidgets('une action du référentiel rejoint l’objectif de son thème, ou un nouvel objectif', (tester) async {
      serveur.repondra({
        ..._reponseOrdinateur(),
        'cartes': [
          {
            'id': 'p-900',
            'libelle': 'Je compare les auto-écoles en ligne',
            'type': 'CONSEIL',
            'theme': 'PAS_DE_PERMIS',
            'titreObjectif': 'Passer mon permis',
          },
          _carteOrange(),
        ],
      });
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);
      await demander(tester, 'je veux le permis et un ordinateur');

      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNWidgets(2));

      // La première carte : le plan a déjà l'objectif « Passer mon permis ».
      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan).first);

      expect(find.text(PocAssistantTextes.actionAjoutee), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsOneWidget);
      expect(magasin.actions.whereType<OnboardingQuestionnaireRequestAction>(), hasLength(1));
      final avecLePermis = await planDeLaDemo(tester);
      expect(avecLePermis.objectives.length, plan.objectives.length);
      final ajoutee = avecLePermis.objectives.firstWhere((objectif) => objectif.theme == 'PAS_DE_PERMIS').actions.first;
      expect(ajoutee.id, 'albert-p-900');
      expect(ajoutee.label, 'Je compare les auto-écoles en ligne');
      expect(ajoutee.kind, ActionPlanActionKind.advice);
      expect(ajoutee.idSolution, 'p-900');
      expect(ajoutee.categorie, 'Mes contraintes personnelles');
      expect(ajoutee.done, isFalse);

      // La seconde : le plan n'a pas d'objectif « Ma vie quotidienne », l'assistant le crée.
      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      expect(find.text(PocAssistantTextes.actionAjoutee), findsNWidgets(2));
      final avecLOrdinateur = await planDeLaDemo(tester);
      expect(avecLOrdinateur.objectives.length, plan.objectives.length + 1);
      final objectif = avecLOrdinateur.objectives.firstWhere((objectif) => objectif.theme == 'VIE_QUOTIDIENNE');
      expect(objectif.id, 'demo-objectif-assistant-VIE_QUOTIDIENNE');
      expect(objectif.title, 'Ma vie quotidienne');
      expect(objectif.actions.single.id, 'albert-p-249');
      expect(objectif.actions.single.url, _lienOrange);
      expect(objectif.actions.single.serviceName, 'Forfait coup de pouce Orange');

      // Le plan relu arrive : les deux cartes suivent le plan.
      magasin.store.dispatch(etat(avecPlan: avecLOrdinateur));
      await tester.pump();
      await tester.pump();

      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNothing);
      expect(find.text(PocAssistantTextes.dansTonPlan.toUpperCase()), findsNWidgets(2));
      await laisserFinir(tester);
    });

    testWidgets('une seconde action du même thème rejoint l’objectif créé par l’assistant', (tester) async {
      serveur
        ..repondra(_reponseOrdinateur())
        ..repondra({
          ..._reponseOrdinateur(),
          'cartes': [
            {
              'id': 'p-901',
              'libelle': 'Je fais le point sur mon budget',
              'type': 'CONSEIL',
              'theme': 'VIE_QUOTIDIENNE',
              'titreObjectif': 'Ma vie quotidienne',
            },
          ],
        });
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);
      await demander(tester, "j'ai pas d'ordi");
      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));
      magasin.store.dispatch(etat(avecPlan: await planDeLaDemo(tester)));
      await tester.pump();
      await tester.pump();

      await demander(tester, 'et pour mon budget ?');
      await toucher(tester, find.text(PocAssistantTextes.ajouterAuPlan));

      final apres = await planDeLaDemo(tester);
      expect(apres.objectives.length, plan.objectives.length + 1);
      final objectif = apres.objectives.firstWhere((objectif) => objectif.theme == 'VIE_QUOTIDIENNE');
      expect([for (final action in objectif.actions) action.id], ['albert-p-249', 'albert-p-901']);
      await laisserFinir(tester);
    });

    testWidgets('une recherche d’offres : ce qu’Albert a compris, et le bouton vers la recherche de l’app', (
      tester,
    ) async {
      serveur.repondra(_reponseRecherche('offres_alternance', motsCles: 'boulangerie', commune: 'Roubaix'));
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await demander(tester, 'une alternance en boulangerie à Roubaix');

      final carte = find.byType(LumoCarteRecherche);
      expect(critere(PocAssistantTextes.tagAlternance), findsOneWidget);
      expect(critere('Boulangerie'), findsOneWidget);
      expect(find.descendant(of: carte, matching: find.text(PocAssistantTextes.autourDe('Roubaix'))), findsOneWidget);
      expect(find.text(PocAssistantTextes.rechercheOffresAlternance), findsOneWidget);
      // L'app ne connaît pas Roubaix pour ce jeune : l'écran de recherche s'ouvrira vide. La carte ne promet pas une
      // recherche prête, et aucune alerte n'est proposée.
      expect(find.text(PocAssistantTextes.rechercheDescription), findsOneWidget);
      expect(find.text(PocAssistantTextes.voirLesOffres), findsOneWidget);
      expect(find.text(PocAssistantTextes.creerUneAlerte), findsNothing);
      await laisserFinir(tester);
    });

    testWidgets('une recherche d’événements : deux événements de la démo, et le bouton ouvre la liste des événements', (
      tester,
    ) async {
      serveur.repondra(_reponseRecherche('evenements'));
      final magasin = _Magasin(etat());
      await ouvrirLaConversation(tester, magasin);

      await demander(tester, 'y a des job dating près de chez moi ?');

      expect(find.text(PocAssistantTextes.voirEvenement), findsNWidgets(2));
      expect(critere(PocAssistantTextes.tagEvenements), findsOneWidget);
      expect(
        find.descendant(of: find.byType(LumoCarteRecherche), matching: find.text(PocAssistantTextes.autourDe('Lille'))),
        findsOneWidget,
      );
      // Une alerte ne se crée que sur des offres.
      expect(find.text(PocAssistantTextes.creerUneAlerte), findsNothing);

      await toucher(tester, find.text(PocAssistantTextes.voirEvenements));

      final lien = magasin.actions.whereType<HandleDeepLinkAction>().single;
      expect(lien.deepLink, isA<EventListDeepLink>());
      await laisserFinir(tester);
    });

    testWidgets('le serveur éteint : l’alerte, puis « Réessayer »', (tester) async {
      serveur
        ..tomberaEnPanne()
        ..repondra(_reponsePermis());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await demander(tester, 'je veux passer le permis');

      expect(find.text(PocAssistantTextes.panneTitre), findsOneWidget);
      expect(find.textContaining(PocAssistantTextes.nonEnvoye), findsOneWidget);
      expect(find.text(_textePermis), findsNothing);

      await toucher(tester, find.text(PocAssistantTextes.reessayer));
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump();

      expect(find.text(PocAssistantTextes.panneTitre), findsNothing);
      expect(find.text(_textePermis), findsOneWidget);
      expect(find.text('je veux passer le permis'), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('les réglages portent l’interrupteur de l’essai', (tester) async {
      await afficher(tester, _Magasin(etat()), const PocAssistantReglagesPage(), pleinePage: true);
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text(PocAssistantTextes.demoAlbert), findsOneWidget);
      expect(find.text(PocAssistantTextes.demoAlbertAide), findsOneWidget);

      await toucher(tester, find.text(PocAssistantTextes.demoAlbert));

      expect(assistant.albertActif, isFalse);
      await laisserFinir(tester);
    });

    testWidgets('sans serveur dans cette version de l’app, les réglages ne changent pas', (tester) async {
      assistant.brancherAlbert(null);

      await afficher(tester, _Magasin(etat()), const PocAssistantReglagesPage(), pleinePage: true);
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text(PocAssistantTextes.demoPanne), findsOneWidget);
      expect(find.text(PocAssistantTextes.demoAlbert), findsNothing);
      await laisserFinir(tester);
    });

    /// Une réponse rapide proposée sous le fil.
    Finder proposition(String libelle) {
      return find.byWidgetPredicate((widget) => widget is DsfrTag && widget.label == libelle);
    }

    /// Le bouton à gauche du champ, qui envoie une photo du CV.
    PocBoutonIcone boutonPhoto(WidgetTester tester) {
      return tester.widget<PocBoutonIcone>(
        find.byWidgetPredicate((widget) => widget is PocBoutonIcone && widget.libelle == PocAssistantTextes.cvJoindre),
      );
    }

    /// La réponse du serveur arrive, la fenêtre du bas finit de se refermer et le fil redescend. Tant que la bulle
    /// d'attente s'affiche, ses points bougent sans fin : on avance le temps à la main.
    Future<void> laisserRepondre(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('le bouton « Envoyer une photo de mon CV » et les deux propositions n’existent que dans l’essai', (
      tester,
    ) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(find.byTooltip(PocAssistantTextes.cvJoindre), findsOneWidget);
      expect(boutonPhoto(tester).onPressed, isNotNull);
      expect(find.text(PocAssistantTextes.parQuoiCommencer), findsOneWidget);
      expect(proposition(PocAssistantTextes.cvChoix), findsOneWidget);
      expect(proposition(PocAssistantTextes.entretienChoix), findsOneWidget);

      assistant.reglerAlbert(false);
      await tester.pump();

      expect(find.byTooltip(PocAssistantTextes.cvJoindre), findsNothing);
      expect(proposition(PocAssistantTextes.cvChoix), findsNothing);
      expect(proposition(PocAssistantTextes.entretienChoix), findsNothing);
      // Les questions du bonjour, elles, ne bougent pas.
      expect(find.text(PocAssistantTextes.demandeBilan), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('une photo de CV : la fenêtre dit où elle part, puis « Je lis ton CV… », l’avis et ses cartes', (
      tester,
    ) async {
      photos.image = _photoDeCv;
      serveur
        ..attente = Completer<void>()
        ..rendraLAvis(_avisCv());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.byTooltip(PocAssistantTextes.cvJoindre));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.cvFenetreTexte), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvFenetreEssai), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvFenetrePdf), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvFenetrePrudence), findsOneWidget);
      // Rien n'a encore été demandé au téléphone, rien n'est parti.
      expect(photos.ouvertures, 0);
      expect(serveur.photos, isEmpty);

      await tester.tap(find.text(PocAssistantTextes.cvFenetreChoisir));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(photos.ouvertures, 1);
      expect(find.text(PocAssistantTextes.cvFenetrePrudence), findsNothing);
      expect(find.byType(PocAssistantPhotoBulle), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvLecture), findsOneWidget);
      expect(find.text(_pointFort), findsNothing);
      // Pendant la lecture, une seconde photo attend.
      expect(boutonPhoto(tester).onPressed, isNull);

      serveur.attente!.complete();
      await laisserRepondre(tester);

      expect(serveur.photos.single.image, _photoDeCv);
      expect(find.text(PocAssistantTextes.cvLecture), findsNothing);
      expect(find.text(_pointFort), findsOneWidget);
      expect(find.byTooltip(PocAssistantTextes.pouceOui), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvAvisSurtitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvConseils(3)), findsOneWidget);
      for (final conseil in _conseilsCv) {
        expect(find.text(conseil), findsOneWidget, reason: conseil);
      }
      // Le troisième conseil n'a pas d'exemple.
      expect(find.text(PocAssistantTextes.cvExemple), findsNWidgets(2));
      expect(find.text(_exemplesCv[0]), findsOneWidget);
      expect(find.text(_exemplesCv[1]), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvQuestion), findsOneWidget);
      expect(find.text(_questionCv), findsOneWidget);
      expect(find.text(PocAssistantTextes.cvFinNonLue), findsNothing);
      expect(find.text(PocAssistantTextes.cvEtApres), findsOneWidget);
      // Sous l'avis, les deux lignes du référentiel, à ajouter au plan.
      expect(find.text('B A-BA CV'), findsOneWidget);
      expect(find.text('CV Designer'), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNWidgets(2));
      expect(proposition(PocAssistantTextes.cvAutrePhoto), findsOneWidget);
      expect(proposition(PocAssistantTextes.entretienChoix), findsOneWidget);
      expect(boutonPhoto(tester).onPressed, isNotNull);
      await laisserFinir(tester);
    });

    testWidgets('« Annuler », ou revenir des photos sans en choisir : rien ne part, rien ne s’affiche', (tester) async {
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.byTooltip(PocAssistantTextes.cvJoindre));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.cancelLabel));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.cvFenetrePrudence), findsNothing);
      expect(photos.ouvertures, 0);

      // Il rouvre la fenêtre, va jusqu'aux photos du téléphone, puis revient sans en choisir une.
      await toucher(tester, find.byTooltip(PocAssistantTextes.cvJoindre));
      await tester.pumpAndSettle();
      await tester.tap(find.text(PocAssistantTextes.cvFenetreChoisir));
      await tester.pumpAndSettle();

      expect(photos.ouvertures, 1);
      expect(serveur.photos, isEmpty);
      expect(find.byType(PocAssistantPhotoBulle), findsNothing);
      // Les propositions du bonjour sont toujours là.
      expect(proposition(PocAssistantTextes.cvChoix), findsOneWidget);
      expect(proposition(PocAssistantTextes.entretienChoix), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('« Avoir un avis sur mon CV » ouvre la même fenêtre ; photos inaccessibles : l’assistant le dit', (
      tester,
    ) async {
      photos.accesRefuse = true;
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, proposition(PocAssistantTextes.cvChoix));
      await tester.pumpAndSettle();

      expect(find.text(PocAssistantTextes.cvFenetrePrudence), findsOneWidget);

      await tester.tap(find.text(PocAssistantTextes.cvFenetreChoisir));
      await tester.pumpAndSettle();

      expect(photos.ouvertures, 1);
      expect(serveur.photos, isEmpty);
      expect(find.text(PocAssistantTextes.cvPhotosIndisponibles), findsOneWidget);
      expect(find.byType(PocAssistantPhotoBulle), findsNothing);
      // Il peut réessayer : la proposition est toujours là.
      expect(proposition(PocAssistantTextes.cvChoix), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('la photo restée sans réponse : « Non envoyé », l’alerte, puis « Réessayer »', (tester) async {
      photos.image = _photoDeCv;
      serveur
        ..tomberaEnPanne()
        ..rendraLAvis(_avisCv());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.byTooltip(PocAssistantTextes.cvJoindre));
      await tester.pumpAndSettle();
      await tester.tap(find.text(PocAssistantTextes.cvFenetreChoisir));
      await tester.pumpAndSettle();

      expect(find.byType(PocAssistantPhotoBulle), findsOneWidget);
      expect(find.textContaining(PocAssistantTextes.nonEnvoye), findsOneWidget);
      expect(find.text(PocAssistantTextes.panneTitre), findsOneWidget);
      expect(find.text(_pointFort), findsNothing);

      await toucher(tester, find.text(PocAssistantTextes.reessayer));
      await laisserRepondre(tester);

      expect(find.text(PocAssistantTextes.panneTitre), findsNothing);
      expect(find.textContaining(PocAssistantTextes.nonEnvoye), findsNothing);
      expect(find.byType(PocAssistantPhotoBulle), findsOneWidget);
      expect(find.text(_pointFort), findsOneWidget);
      expect(serveur.photos, hasLength(2));
      await laisserFinir(tester);
    });

    testWidgets('une image qui n’est pas un CV : la phrase du serveur, sans avis ni pouces', (
      tester,
    ) async {
      photos.image = _photoDeCv;
      serveur.rendraLAvis(_avisSansCv());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, find.byTooltip(PocAssistantTextes.cvJoindre));
      await tester.pumpAndSettle();
      await tester.tap(find.text(PocAssistantTextes.cvFenetreChoisir));
      await tester.pumpAndSettle();

      expect(find.byType(PocAssistantPhotoBulle), findsOneWidget);
      expect(find.text(_imageSansCv), findsOneWidget);
      expect(find.byType(PocAssistantCarteAvisCv), findsNothing);
      expect(find.byTooltip(PocAssistantTextes.pouceOui), findsNothing);
      expect(proposition(PocAssistantTextes.cvAutrePhoto), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('un entretien : le poste, « Question 1 sur 4 », le champ « Ta réponse », puis le bilan', (
      tester,
    ) async {
      prevoirLEntretien(5);
      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(find.text(PocAssistantTextes.saisieLabel), findsOneWidget);

      await toucher(tester, proposition(PocAssistantTextes.entretienChoix));
      await laisserRepondre(tester);

      expect(find.text(PocAssistantTextes.entretienPoste), findsOneWidget);
      expect(find.text(PocAssistantTextes.entretienLabel), findsOneWidget);
      expect(find.text(PocAssistantTextes.saisieLabel), findsNothing);
      expect(proposition(PocAssistantTextes.entretienArreter), findsOneWidget);
      // Pendant l'entretien, le bouton de la photo laisse sa place au champ.
      expect(find.byTooltip(PocAssistantTextes.cvJoindre), findsNothing);
      expect(serveur.etapes, isEmpty);

      await demander(tester, _poste);

      expect(find.text(PocAssistantTextes.entretienDebut(_poste)), findsOneWidget);
      expect(find.text(PocAssistantTextes.entretienQuestion(1, 4)), findsOneWidget);
      expect(find.text(_questions[0]), findsOneWidget);
      // La première question est fixe, écrite dans l'app : elle ne se note pas.
      expect(find.byTooltip(PocAssistantTextes.pouceOui), findsNothing);

      await demander(tester, 'J’ai 21 ans et j’aime le sport.');

      expect(find.text(_retours[0]), findsOneWidget);
      expect(find.text(PocAssistantTextes.entretienQuestion(2, 4)), findsOneWidget);
      expect(find.text(_questions[1]), findsOneWidget);
      // Le retour sur sa réponse est rédigé par Albert : il se note.
      expect(find.byTooltip(PocAssistantTextes.pouceOui), findsOneWidget);

      await demander(tester, 'Réponse 2');
      await demander(tester, 'Réponse 3');

      expect(find.text(PocAssistantTextes.entretienQuestion(4, 4)), findsOneWidget);
      expect(find.byType(PocAssistantCarteBilanEntretien), findsNothing);

      await demander(tester, 'Réponse 4');

      expect(serveur.etapes, hasLength(5));
      expect(find.text(_retours[3]), findsOneWidget);
      expect(find.text(PocAssistantTextes.entretienBilanSurtitre), findsOneWidget);
      expect(find.text(PocAssistantTextes.entretienPointsForts), findsOneWidget);
      expect(find.text(_pointsForts), findsOneWidget);
      expect(find.text(PocAssistantTextes.entretienATravailler), findsOneWidget);
      expect(find.text(_aTravailler), findsOneWidget);
      expect(find.text(_encouragement), findsOneWidget);
      // Sous le bilan, les deux lignes du référentiel, à ajouter au plan.
      expect(find.text('B A-BA entretien'), findsOneWidget);
      expect(find.text(PocAssistantTextes.ajouterAuPlan), findsNWidgets(2));
      // L'entretien est fini : le champ habituel et le bouton de la photo reviennent, avec les deux propositions.
      expect(find.text(PocAssistantTextes.saisieLabel), findsOneWidget);
      expect(find.text(PocAssistantTextes.entretienLabel), findsNothing);
      expect(boutonPhoto(tester).onPressed, isNotNull);
      expect(proposition(PocAssistantTextes.cvChoix), findsOneWidget);
      expect(proposition(PocAssistantTextes.entretienChoix), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('« Arrêter l’entretien » rend le champ habituel et le bouton de la photo', (tester) async {
      prevoirLEntretien(1);
      await ouvrirLaConversation(tester, _Magasin(etat()));
      await toucher(tester, proposition(PocAssistantTextes.entretienChoix));
      await laisserRepondre(tester);
      await demander(tester, _poste);

      await toucher(tester, proposition(PocAssistantTextes.entretienArreter));
      await laisserRepondre(tester);

      expect(find.text(PocAssistantTextes.entretienArrete), findsOneWidget);
      expect(find.text(PocAssistantTextes.saisieLabel), findsOneWidget);
      expect(boutonPhoto(tester).onPressed, isNotNull);
      expect(proposition(PocAssistantTextes.entretienArreter), findsNothing);
      expect(proposition(PocAssistantTextes.entretienChoix), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('les points clés, les sources et « Pour aller plus loin » d’une réponse d’Albert', (tester) async {
      serveur.repondra(_reponsePermisComplete());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await demander(tester, 'je veux passer le permis');

      expect(find.text(_textePermis), findsOneWidget);
      expect(find.text(_pointPermis), findsOneWidget);
      final sources = find.byType(LumoSources);
      expect(find.text(PocAssistantTextes.sources), findsOneWidget);
      expect(find.descendant(of: sources, matching: find.text('Mes aides France travail')), findsOneWidget);
      expect(find.descendant(of: sources, matching: find.text('Permis à 1 euro')), findsOneWidget);
      expect(find.text(PocAssistantTextes.pourAllerPlusLoin), findsOneWidget);
      for (final suite in _suitesPermis) {
        expect(proposition(suite), findsOneWidget, reason: suite);
      }
      await laisserFinir(tester);
    });

    testWidgets('une réponse sans source du serveur : le bloc « Sources » ne s’affiche pas', (tester) async {
      serveur.repondra(_reponsePermis());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await demander(tester, 'je veux passer le permis');

      expect(find.text(_textePermis), findsOneWidget);
      expect(find.text('Permis à 1 euro'), findsOneWidget);
      expect(find.byType(LumoSources), findsNothing);
      await laisserFinir(tester);
    });

    testWidgets('le rappel d’une candidature : la relance rédigée par Albert, à copier', (tester) async {
      assistant.ouvrir(contexte());
      assistant.passerAuLendemain(contexte());
      serveur
        ..attente = Completer<void>()
        ..rendraLaRelance(_relance());
      await ouvrirLaConversation(tester, _Magasin(etat()));

      await toucher(tester, proposition(PocAssistantTextes.relanceOui));
      await tester.pump();

      expect(find.text(PocAssistantTextes.relancePreparation), findsOneWidget);
      expect(find.byType(LumoCarteRelance), findsNothing);

      serveur.attente!.complete();
      await laisserRepondre(tester);

      expect(find.text(PocAssistantTextes.relancePreparation), findsNothing);
      expect(find.text(PocAssistantTextes.relanceIntro), findsOneWidget);
      expect(find.text(_messageDeRelance), findsOneWidget);
      expect(find.text(_conseilsDeRelance), findsOneWidget);
      expect(find.text(PocAssistantTextes.relanceCopier), findsOneWidget);
      await laisserFinir(tester);
    });

    testWidgets('au retour du jeune, « Pose ta question » propose encore l’avis sur le CV et l’entretien', (
      tester,
    ) async {
      assistant.ouvrir(contexte());
      assistant.effacer();

      await ouvrirLaConversation(tester, _Magasin(etat()));

      expect(find.byType(LumoPourToi), findsOneWidget);
      expect(find.text(PocAssistantTextes.poseTaQuestion), findsOneWidget);
      expect(proposition(PocAssistantTextes.questionCariste), findsOneWidget);
      expect(proposition(PocAssistantTextes.cvChoix), findsOneWidget);
      expect(proposition(PocAssistantTextes.entretienChoix), findsOneWidget);
      await laisserFinir(tester);
    });
  });
}
