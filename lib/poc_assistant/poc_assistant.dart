import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_albert.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_photo.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';

// POC « assistant IA », mode démo. Il n'y a pas d'IA derrière : ce fichier reconnaît quelques demandes à leurs mots
// et répond avec des phrases écrites à l'avance et les vraies actions du plan du jeune. Le fil, les réglages et les
// rappels vivent en mémoire jusqu'à la prochaine entrée en démo. Rien ne part sur le réseau.
//
// Seule exception, l'essai « Albert » (07/12/2026), dans une version compilée exprès avec l'adresse d'un serveur
// local : la demande du jeune part à ce serveur, qui fait rédiger la réponse par Albert (voir
// poc_assistant_albert.dart). Le message de sécurité, le point sur le plan, les rappels et les bravos restent écrits
// ici. Dans cet essai, le jeune peut aussi envoyer une photo de son CV pour avoir un avis, et s'entraîner à un
// entretien : l'app pose le cadre (quel poste, où il en est), Albert rédige les conseils et les questions.

enum PocAssistantIntention {
  detresse,
  permis,
  sma,
  smv,
  immersion,
  emploi,
  formation,
  metier,
  benevolat,
  finDeMois,
  sante,
  bilan,
  horsSujet,
  vague,
  merci,
  salut,
  rien,
}

// L'ordre compte : « passer le permis mais j'ai pas d'argent » parle du permis, pas des fins de mois.
const _motsParIntention = <PocAssistantIntention, List<String>>{
  PocAssistantIntention.detresse: [
    ' envie de tout arreter',
    ' en peux plus',
    ' idees noires',
    ' suicid',
    ' envie de mourir',
    ' me tuer ',
    ' plus envie de vivre',
    ' me faire du mal',
    ' en finir ',
  ],
  PocAssistantIntention.permis: [' permis', ' auto ecole', ' code de la route', ' conduire'],
  PocAssistantIntention.sma: [' sma ', ' militaire adapte'],
  PocAssistantIntention.smv: [' smv ', ' militaire volontaire', ' armee'],
  PocAssistantIntention.immersion: [' tester un metier', ' immersion', ' stage'],
  PocAssistantIntention.emploi: [
    ' boulot',
    ' emploi',
    ' job',
    ' travail',
    ' gagner de l argent',
    ' offre',
    ' embauche',
    ' cdi ',
    ' cdd ',
  ],
  PocAssistantIntention.formation: [' me former', ' formation', ' alternance', ' apprentissage', ' diplome'],
  PocAssistantIntention.metier: [' metier', ' orientation', ' m orienter'],
  PocAssistantIntention.benevolat: [' benevol', ' m engager', ' service civique', ' volontariat'],
  PocAssistantIntention.finDeMois: [
    ' fin de mois',
    ' fins de mois',
    ' finir le mois',
    ' argent',
    ' aide alimentaire',
    ' manger',
    ' facture',
  ],
  PocAssistantIntention.sante: [' sante', ' medecin', ' mutuelle', ' me soigner', ' psy'],
  PocAssistantIntention.bilan: [' ou j en suis', ' ou en suis je', ' mon plan', ' mon avancement', ' ma progression'],
  PocAssistantIntention.horsSujet: [
    ' expose',
    ' devoir',
    ' redaction',
    ' dissertation',
    ' recette',
    ' blague',
    ' meteo',
    ' foot',
    ' poeme',
    ' chanson',
    ' film',
    ' jeu video',
    ' jeux video',
  ],
  PocAssistantIntention.vague: [' sais pas', ' je ne sais', ' aucune idee', ' perdu'],
  PocAssistantIntention.merci: [' merci'],
  PocAssistantIntention.salut: [' bonjour', ' salut', ' coucou', ' hello', ' bonsoir'],
};

const _sansAccent = <String, String>{
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'œ': 'oe',
};

final _lettreOuChiffre = RegExp(r'[a-z0-9]');
final _espaces = RegExp(r'\s+');

// Essai « Albert » : nombre de messages passés renvoyés au serveur, et mots qui ne disent rien d'un événement.
const _toursAlbertAuPlus = 8;
const _motsSansSens = {
  'de',
  'du',
  'des',
  'le',
  'la',
  'les',
  'un',
  'une',
  'et',
  'en',
  'au',
  'aux',
  'pour',
  'sur',
  'dans',
  'pres',
  'chez',
  'moi',
  'evenement',
  'evenements',
};

/// Minuscules, sans accent ni ponctuation, entouré d'espaces : « J'en peux plus ! » → « j en peux plus ».
String _normaliser(String texte) {
  final sortie = StringBuffer();
  for (final rune in texte.toLowerCase().runes) {
    final caractere = String.fromCharCode(rune);
    sortie.write(_sansAccent[caractere] ?? (_lettreOuChiffre.hasMatch(caractere) ? caractere : ' '));
  }
  return ' ${sortie.toString().replaceAll(_espaces, ' ').trim()} ';
}

/// Ce que le jeune demande, reconnu à ses mots. Sans mot connu, l'assistant dit qu'il n'a rien trouvé.
PocAssistantIntention pocAssistantIntention(String demande) {
  final texte = _normaliser(demande);
  for (final entree in _motsParIntention.entries) {
    if (entree.value.any(texte.contains)) return entree.key;
  }
  return PocAssistantIntention.rien;
}

enum _TypeRelance { reprise, fil, evenement }

class _Relance {
  const _Relance(this.type, {this.cible, this.rappel = false});

  final _TypeRelance type;
  final String? cible;

  /// Vrai quand le jeune a demandé ce rappel (« Oui, demain ») pour une action pas encore faite.
  final bool rappel;
}

/// Essai « Albert » : un entraînement à un entretien en cours. Le serveur ne garde rien : l'app retient le poste
/// visé, les questions déjà posées et les réponses du jeune, et lui renvoie le tout à chaque étape.
class _Entretien {
  /// null tant que le jeune n'a pas dit pour quel poste il s'entraîne.
  String? poste;

  /// La question à laquelle le jeune est en train de répondre.
  String? question;
  List<PocAssistantAlbertEchange> echanges = const [];
}

// Essai « Albert » : ce que l'assistant propose en plus de ses réponses, et qui n'existe pas dans la démo.
const _choixCvEntretien = [
  PocAssistantChoix(PocAssistantTextes.cvChoix, PocAssistantGeste.avisCv),
  PocAssistantChoix(PocAssistantTextes.entretienChoix, PocAssistantGeste.entretien),
];
const _choixArretEntretien = [
  PocAssistantChoix(PocAssistantTextes.entretienArreter, PocAssistantGeste.arreterEntretien),
];
const _gestesDAlbert = {PocAssistantGeste.avisCv, PocAssistantGeste.entretien, PocAssistantGeste.arreterEntretien};
const _posteAuPlus = 80;

class PocAssistant extends ChangeNotifier {
  PocAssistant._();

  static final instance = PocAssistant._();

  /// Temps pendant lequel l'assistant « cherche » avant de répondre. Les tests le mettent à zéro.
  Duration delaiReponse = const Duration(milliseconds: 1300);

  /// Temps avant la réponse à un bouton, ou avant un second message.
  Duration delaiSuite = const Duration(milliseconds: 700);

  PocAssistantDonnees _donnees = PocAssistantDonnees.vide;
  bool _pret = false;
  int _generation = 0;
  int _prochainId = 0;

  bool _introVue = false;
  bool _rappelsAccueil = true;
  bool _rappelsNotification = true;
  bool _panneSimulee = false;
  int _jour = 0;

  final _fil = <PocAssistantElement>[];
  final _avis = <int, bool>{};
  List<PocAssistantChoix> _choix = const [];
  String? _titreChoix;
  bool _recherche = false;

  String? _motAccueil;
  bool _pastilleAccueil = false;
  PocAssistantNotification? _notification;
  _Relance? _relance;

  String? _actionOuverte;
  String? _actionSuivie;
  String? _actionRegardee;
  bool _rappelDemande = false;
  final _reprisesFaites = <String>{};
  final _objectifsEcartes = <String>{};
  final _objectifsProposes = <String>{};
  bool _evenementPropose = false;
  final _objectifsRepondus = <String, bool>{};
  final _objectifsNouveaux = <String>{};

  // Essai « Albert » : null dans toutes les versions distribuées, l'assistant est alors celui de la démo.
  PocAssistantAlbertClient? _albert = pocAssistantAlbertParDefaut();
  bool _albertActif = true;
  // Les seuls messages renvoyés au serveur comme contexte : ceux échangés avec Albert. Les phrases écrites à
  // l'avance, qui contiennent le prénom du jeune, n'en font pas partie.
  final _toursAlbert = <PocAssistantAlbertTour>[];
  _Entretien? _entretien;
  // Ce que dit la bulle d'attente quand ce n'est pas « Je cherche dans les services… ».
  String? _attente;

  /// Vrai dans une version de l'app compilée avec l'adresse du serveur de l'essai.
  bool get albertDisponible => _albert != null;

  /// Vrai quand les demandes du jeune partent au serveur ; faux quand l'assistant lit ses réponses écrites à l'avance.
  bool get albertActif => _albert != null && _albertActif;

  /// Essai « Albert » : vrai pendant un entraînement à un entretien. Chaque message du jeune est alors le poste visé,
  /// puis une réponse au recruteur.
  bool get entretienEnCours => _entretien != null;

  /// Ce que dit la bulle d'attente : « Je cherche dans les services… », « Je lis ton CV… », « Je lis ta réponse… ».
  String get texteRecherche => _attente ?? PocAssistantTextes.recherche;

  /// Les tests branchent un faux serveur ; null remet l'assistant de la démo.
  @visibleForTesting
  void brancherAlbert(PocAssistantAlbertClient? client) {
    _albert = client;
    _albertActif = true;
    _entretien = null;
  }

  /// Réglage « Réponses rédigées par Albert », pour comparer avec les réponses de la démo.
  void reglerAlbert(bool actif) {
    if (_albert == null || _albertActif == actif) return;
    _albertActif = actif;
    if (!actif) {
      // L'avis sur un CV et l'entraînement à un entretien n'existent qu'avec Albert.
      _entretien = null;
      _proposer([
        for (final choix in _choix)
          if (!_gestesDAlbert.contains(choix.geste)) choix,
      ], titre: _titreChoix);
    }
    if (_fil.isNotEmpty) {
      _ligne(actif ? PocAssistantTextes.albertActive : PocAssistantTextes.albertCoupe, information: true);
    }
    notifyListeners();
  }

  bool get introVue => _introVue;

  bool get rappelsAccueil => _rappelsAccueil;

  bool get rappelsNotification => _rappelsNotification;

  bool get panneSimulee => _panneSimulee;

  /// Jours passés depuis le début de la démo (« Passer au lendemain », dans les réglages).
  int get jour => _jour;

  List<PocAssistantElement> get fil => List.unmodifiable(_fil);

  List<PocAssistantChoix> get choix => _choix;

  String? get titreChoix => _titreChoix;

  bool get recherche => _recherche;

  /// Ce que dit la ligne de l'assistant sur l'accueil ; null = son invite habituelle.
  String? get motAccueil => _motAccueil;

  bool get pastilleAccueil => _pastilleAccueil;

  PocAssistantNotification? get notification => _notification;

  /// Action dont le jeune vient d'ouvrir le lien : à son retour, l'assistant demande « Tu as pu le faire ? ».
  String? get actionOuverte => _actionOuverte;

  bool? avis(int messageId) => _avis[messageId];

  /// null = pas encore de réponse à la proposition ; vrai = ajouté au plan ; faux = refusé.
  bool? objectifRepondu(String objectifId) => _objectifsRepondus[objectifId];

  bool estNouveau(String objectifId) => _objectifsNouveaux.contains(objectifId);

  /// Chaque entrée en démo repart d'une conversation vide, réglages d'origine.
  void demarrerDemo() {
    _generation++;
    _introVue = false;
    _rappelsAccueil = true;
    _rappelsNotification = true;
    _panneSimulee = false;
    _albertActif = true;
    _jour = 0;
    _objectifsRepondus.clear();
    _objectifsNouveaux.clear();
    _viderLeFil();
    notifyListeners();
  }

  /// Lit les fichiers de la démo (plan, offres, événements). Une seule fois : ensuite, il n'y a plus rien à attendre.
  Future<void> preparer() async {
    if (_pret) return;
    _donnees = await PocAssistantDonnees.charger();
    _pret = true;
  }

  void accepterIntro() {
    if (_introVue) return;
    _introVue = true;
    notifyListeners();
  }

  /// La conversation s'affiche : premier bonjour, ou relance du jour si une attend.
  void ouvrir(PocAssistantContexte contexte) {
    if (_fil.isEmpty) _saluer(contexte);
    final relance = _relance;
    if (relance != null) {
      _relance = null;
      _ajouterRelance(relance, contexte);
    }
    _motAccueil = null;
    _pastilleAccueil = false;
    _notification = null;
    notifyListeners();
  }

  Future<void> demander(String texte, PocAssistantContexte contexte) async {
    final demande = texte.trim();
    if (demande.isEmpty || _recherche) return;
    final generation = _generation;
    _proposer(const []);
    if (_panneSimulee) {
      _panneSimulee = false;
      _ajouter(PocAssistantMessageJeune(_id(), texte: demande, date: clock.now(), nonEnvoye: true));
      _ajouter(PocAssistantPanne(_id(), demande: demande));
      if (_entretien != null) _proposer(_choixArretEntretien);
      notifyListeners();
      return;
    }
    final messageId = _jeune(demande);
    final intention = pocAssistantIntention(demande);
    // Le message de sécurité est fixe et s'affiche tout de suite : l'assistant ne « cherche » pas. Dans l'essai
    // « Albert », une telle demande ne quitte pas le téléphone, et l'assistant ne joue plus le recruteur.
    if (intention == PocAssistantIntention.detresse) {
      _entretien = null;
      _ajouter(PocAssistantMessageSecurite(_id(), date: clock.now()));
      notifyListeners();
      return;
    }
    // Essai « Albert » : pendant un entraînement à un entretien, le message est le poste visé, puis une réponse au
    // recruteur.
    if (albertActif && _entretien != null) {
      await _continuerLEntretien(demande, messageId, contexte);
      return;
    }
    // Essai « Albert » : la demande part au serveur. Le point sur le plan reste écrit ici, le serveur ne connaît pas
    // le plan du jeune.
    if (albertActif && intention != PocAssistantIntention.bilan) {
      await _demanderAAlbert(demande, messageId, contexte);
      return;
    }
    await _chercher(() => _repondre(intention, contexte));
    if (generation != _generation) return;
    if (intention == PocAssistantIntention.emploi && _doitProposerLObjectifEmploi(contexte)) {
      _objectifsProposes.add(pocAssistantObjectifEmploiId);
      await _chercher(() {
        final objectif = _donnees.objectifEmploi;
        _ia(PocAssistantTextes.objectifAbsent(objectif.titre), pieces: [PocAssistantPieceObjectif(objectif)]);
      }, delai: delaiSuite);
    }
  }

  /// Après une panne : le message resté « non envoyé » repart. Dans l'essai « Albert », la photo d'un CV aussi.
  Future<void> reessayer(PocAssistantPanne panne, PocAssistantContexte contexte) async {
    final index = _fil.indexOf(panne);
    final photo = panne.photo;
    // Pendant une recherche, rien ne repart : le message resté sans réponse ne doit pas disparaître pour autant.
    if (index < 0 || _recherche || (photo != null && !albertActif)) return;
    _fil.removeAt(index);
    if (index > 0) {
      final nonEnvoye = switch (_fil[index - 1]) {
        PocAssistantMessageJeune(:final nonEnvoye) || PocAssistantPhotoJeune(:final nonEnvoye) => nonEnvoye,
        _ => false,
      };
      if (nonEnvoye) _fil.removeAt(index - 1);
    }
    if (photo != null) return envoyerCv(photo, contexte);
    await demander(panne.demande, contexte);
  }

  /// Essai « Albert » : la photo d'un CV part au serveur, qui la fait lire par Albert, masque les coordonnées, puis
  /// fait rédiger un avis. Sans réponse, la photo reste « non envoyée », avec de quoi réessayer.
  Future<void> envoyerCv(Uint8List image, PocAssistantContexte contexte) async {
    final client = _albert;
    if (client == null || !_albertActif || _recherche || _entretien != null || image.isEmpty) return;
    final generation = _generation;
    _proposer(const []);
    final photoId = _id();
    if (_panneSimulee) {
      _panneSimulee = false;
      _ajouter(PocAssistantPhotoJeune(photoId, image: image, date: clock.now(), nonEnvoye: true));
      _ajouter(PocAssistantPanne(_id(), demande: PocAssistantTextes.cvPhotoA11y, photo: image));
      notifyListeners();
      return;
    }
    // Trop lourde, la photo ne part pas : le serveur la refuserait.
    if (image.length > pocAssistantPhotoPoidsMax) {
      _ajouter(PocAssistantPhotoJeune(photoId, image: image, date: clock.now(), nonEnvoye: true));
      _ia(PocAssistantTextes.cvTropLourd);
      _proposer(const [PocAssistantChoix(PocAssistantTextes.cvAutrePhoto, PocAssistantGeste.avisCv)]);
      notifyListeners();
      return;
    }
    _ajouter(PocAssistantPhotoJeune(photoId, image: image, date: clock.now()));
    _recherche = true;
    _attente = PocAssistantTextes.cvLecture;
    notifyListeners();
    PocAssistantAlbertAvisCv? avis;
    try {
      avis = await client.avisSurCv(profil: contexte.profil, image: image);
    } catch (_) {
      avis = null;
    }
    // La conversation a été effacée, ou la démo relancée, pendant l'attente.
    if (generation != _generation) return;
    _recherche = false;
    _attente = null;
    if (avis == null) {
      _signalerLaPanne(photoId, PocAssistantTextes.cvPhotoA11y, photo: image);
    } else {
      _afficherLAvis(avis, contexte);
    }
    notifyListeners();
  }

  /// Essai « Albert » : les photos du téléphone ne se sont pas ouvertes (accès refusé, par exemple).
  void photosIndisponibles() {
    _ia(PocAssistantTextes.cvPhotosIndisponibles);
    notifyListeners();
  }

  /// Réponse rapide touchée sous le fil. Les gestes qui ouvrent un écran sont menés par la page ; ici, la suite de
  /// la conversation.
  Future<void> choisir(PocAssistantChoix choix, PocAssistantContexte contexte) async {
    if (_recherche) return;
    switch (choix.geste) {
      case PocAssistantGeste.demander:
        return demander(choix.libelle, contexte);
      case PocAssistantGeste.ecrireConseiller:
        return;
      case PocAssistantGeste.dejaFait || PocAssistantGeste.evenementOui || PocAssistantGeste.metierEnTete:
        _proposer(const []);
        _jeune(choix.libelle);
        notifyListeners();
        return;
      case PocAssistantGeste.plusTard:
        return _repondreAuChoix(choix, PocAssistantTextes.reponsePlusTard);
      case PocAssistantGeste.autreChose:
        return _repondreAuChoix(choix, PocAssistantTextes.reponseAutreChose, puis: () => _proposer(_departs(contexte)));
      case PocAssistantGeste.rappelDemain || PocAssistantGeste.rappelWeekEnd:
        _actionSuivie = choix.cible;
        _rappelDemande = true;
        final reponse = choix.geste == PocAssistantGeste.rappelDemain
            ? PocAssistantTextes.reponseRappelDemain
            : PocAssistantTextes.reponseRappelWeekEnd;
        final coupes = !_rappelsAccueil && !_rappelsNotification;
        return _repondreAuChoix(choix, coupes ? reponse + PocAssistantTextes.rappelsCoupes : reponse);
      case PocAssistantGeste.rappelNon:
        return _repondreAuChoix(choix, PocAssistantTextes.reponseRappelNon);
      case PocAssistantGeste.raison:
        return _repondreAuChoix(choix, PocAssistantTextes.reponseRaison);
      case PocAssistantGeste.pasMaintenant:
        return _repondreAuChoix(choix, PocAssistantTextes.reponsePasMaintenant);
      case PocAssistantGeste.plusDActualite:
        if (choix.cible case final objectifId?) _objectifsEcartes.add(objectifId);
        return _repondreAuChoix(choix, PocAssistantTextes.reponsePlusDActualite);
      case PocAssistantGeste.evenementNon:
        return _repondreAuChoix(choix, PocAssistantTextes.reponseEvenementNon);
      case PocAssistantGeste.autreQuestion:
        return _repondreAuChoix(choix, PocAssistantTextes.reponseAutreQuestion);
      case PocAssistantGeste.suite:
        _proposer(const []);
        _jeune(choix.libelle);
        return _chercher(() => _repondreLaSuite(contexte), delai: delaiSuite);
      case PocAssistantGeste.avisCv:
        // La page ouvre le choix de la photo : rien ne change ici tant que le jeune n'en a pas choisi une.
        return;
      case PocAssistantGeste.entretien:
        return _demarrerLEntretien(choix);
      case PocAssistantGeste.arreterEntretien:
        return _arreterLEntretien(choix);
    }
  }

  /// Essai « Albert » : avant de jouer le recruteur, l'assistant demande pour quel poste le jeune s'entraîne.
  Future<void> _demarrerLEntretien(PocAssistantChoix choix) async {
    if (!albertActif) return;
    _entretien = _Entretien();
    _proposer(const []);
    _jeune(choix.libelle);
    await _chercher(() {
      _ia(PocAssistantTextes.entretienPoste);
      _proposer(_choixArretEntretien);
    }, delai: delaiSuite);
  }

  Future<void> _arreterLEntretien(PocAssistantChoix choix) {
    _entretien = null;
    // Une réponse restée sans retour ne repartira pas : il n'y a plus d'entretien pour la recevoir.
    _fil.removeWhere((element) => element is PocAssistantPanne);
    return _repondreAuChoix(
      choix,
      PocAssistantTextes.entretienArrete,
      puis: () => _proposer(albertActif ? _choixCvEntretien : const []),
    );
  }

  /// Le premier message dit le poste ; les suivants répondent à la question posée. Le serveur reçoit le profil, le
  /// poste et tout l'entretien jusqu'ici. Sans réponse de sa part, le message reste « non envoyé » et l'entretien
  /// attend au même endroit.
  Future<void> _continuerLEntretien(String demande, int messageId, PocAssistantContexte contexte) async {
    final client = _albert;
    final entretien = _entretien;
    if (client == null || entretien == null) return;
    final question = entretien.question;
    final poste = entretien.poste ?? _posteDe(demande);
    if (poste.length < 2) {
      _ia(PocAssistantTextes.entretienPosteVide);
      _proposer(_choixArretEntretien);
      notifyListeners();
      return;
    }
    final echanges = [
      ...entretien.echanges,
      if (question != null) PocAssistantAlbertEchange(question: question, reponse: demande),
    ];
    final generation = _generation;
    _recherche = true;
    _attente = question == null ? PocAssistantTextes.entretienPreparation : PocAssistantTextes.entretienLecture;
    notifyListeners();
    PocAssistantAlbertEtape? etape;
    try {
      etape = await client.entretien(profil: contexte.profil, poste: poste, echanges: echanges);
    } catch (_) {
      etape = null;
    }
    // La conversation a été effacée, ou la démo relancée, pendant l'attente.
    if (generation != _generation) return;
    _recherche = false;
    _attente = null;
    // L'essai a été coupé dans les réglages pendant l'attente : il n'y a plus d'entretien à continuer.
    if (!identical(_entretien, entretien)) {
      notifyListeners();
      return;
    }
    if (etape == null) {
      _signalerLaPanne(messageId, demande);
      _proposer(_choixArretEntretien);
    } else {
      _afficherLEtape(etape, entretien, poste: poste, echanges: echanges, contexte: contexte);
    }
    notifyListeners();
  }

  void _afficherLEtape(
    PocAssistantAlbertEtape etape,
    _Entretien entretien, {
    required String poste,
    required List<PocAssistantAlbertEchange> echanges,
    required PocAssistantContexte contexte,
  }) {
    // Le message de sécurité reste celui de l'app, et l'entraînement s'arrête.
    if (etape.detresse) {
      _entretien = null;
      _ajouter(PocAssistantMessageSecurite(_id(), date: clock.now()));
      return;
    }
    entretien
      ..poste = poste
      ..echanges = echanges;
    final retour = etape.retour;
    final bilan = etape.bilan;
    if (bilan != null) {
      _entretien = null;
      _retenirPourAlbert(
        PocAssistantTextes.entretienPourAlbert(poste),
        [?retour, bilan.pointsForts, bilan.aTravailler].join(' '),
      );
      _ia(
        retour ?? PocAssistantTextes.entretienFini,
        parAlbert: retour != null,
        pieces: [
          PocAssistantPieceBilanEntretien(bilan),
          for (final service in _servicesDe(etape.cartes, contexte)) PocAssistantPieceService(service),
        ],
      );
      _proposer(_choixCvEntretien);
      return;
    }
    final suivante = etape.question;
    if (suivante == null) return;
    entretien.question = suivante;
    final piece = PocAssistantPieceQuestion(numero: etape.numero, sur: etape.sur, texte: suivante);
    // La première question est fixe : seul le retour sur une réponse est rédigé par Albert.
    if (retour == null) {
      _ia(PocAssistantTextes.entretienDebut(poste), pieces: [piece]);
    } else {
      _ia(retour, parAlbert: true, pieces: [piece]);
    }
    _proposer(_choixArretEntretien);
  }

  /// Le poste visé, tel que le jeune l'a écrit : une ligne, 80 caractères au plus.
  String _posteDe(String demande) {
    final poste = demande.replaceAll(_espaces, ' ').trim();
    return poste.length > _posteAuPlus ? poste.substring(0, _posteAuPlus).trim() : poste;
  }

  void _afficherLAvis(PocAssistantAlbertAvisCv avis, PocAssistantContexte contexte) {
    // L'image n'a pas été reconnue comme un CV : la phrase vient du serveur, pas d'Albert.
    if (!avis.lu) {
      _ia(avis.texte);
      _proposer(const [PocAssistantChoix(PocAssistantTextes.cvAutrePhoto, PocAssistantGeste.avisCv)]);
      return;
    }
    // Le contexte gardé pour la suite : une phrase fixe et les conseils d'Albert, jamais le contenu du CV.
    _retenirPourAlbert(
      PocAssistantTextes.cvPourAlbert,
      [avis.texte, for (final conseil in avis.conseils) conseil.quoi].join(' '),
    );
    _ia(
      avis.texte,
      parAlbert: true,
      pieces: [
        PocAssistantPieceAvisCv(conseils: avis.conseils, question: avis.question, finNonLue: avis.finNonLue),
        for (final service in _servicesDe(avis.cartes, contexte)) PocAssistantPieceService(service),
      ],
    );
    _proposer(const [
      PocAssistantChoix(PocAssistantTextes.cvAutrePhoto, PocAssistantGeste.avisCv),
      PocAssistantChoix(PocAssistantTextes.entretienChoix, PocAssistantGeste.entretien),
    ]);
  }

  /// Le jeune ouvre le lien ou l'écran d'une action : l'assistant lui demandera s'il a pu la faire.
  void lienOuvert(String actionId) {
    _actionOuverte = actionId;
    _actionRegardee = actionId;
  }

  /// « Tu as pu le faire ? » est refermée sans réponse.
  void questionRefermee() => _actionOuverte = null;

  /// L'action vient d'être déclarée faite (fenêtre de déclaration) : bravo, avancement, action suivante.
  void actionDeclaree(String actionId, PocAssistantContexte contexte) {
    _actionOuverte = null;
    _actionRegardee = actionId;
    if (_actionSuivie == actionId) _actionSuivie = null;
    _proposer(const []);
    _ligne(PocAssistantTextes.actionEnregistree);
    final objectif = contexte.objectifDe(actionId);
    if (objectif == null) {
      _ia(PocAssistantTextes.bravoSimple(contexte.prenom));
      notifyListeners();
      return;
    }
    final suivante = _premiereAFaire(objectif);
    if (suivante == null) {
      _ia(
        PocAssistantTextes.bravoObjectifTermine(contexte.prenom, objectif.title),
        pieces: [PocAssistantPieceProgression.de(objectif)],
      );
      _proposer([const PocAssistantChoix(PocAssistantTextes.autreChose, PocAssistantGeste.autreChose)]);
      notifyListeners();
      return;
    }
    _actionSuivie = suivante.id;
    _rappelDemande = false;
    final nomCourt = PocAssistantTextes.nomCourt(objectif.theme, objectif.title);
    final suite = PocAssistantTextes.suite[suivante.id];
    _ia(
      suite != null
          ? PocAssistantTextes.bravoSuite(contexte.prenom, nomCourt, suite)
          : PocAssistantTextes.bravoSuiteGenerique(contexte.prenom, nomCourt),
      pieces: [
        PocAssistantPieceProgression.de(objectif),
        PocAssistantPieceService(PocAssistantService.depuisAction(suivante)),
      ],
    );
    _proposer(const [
      PocAssistantChoix(PocAssistantTextes.plusTard, PocAssistantGeste.plusTard),
      PocAssistantChoix(PocAssistantTextes.autreChose, PocAssistantGeste.autreChose),
    ]);
    notifyListeners();
  }

  Future<void> pasEncore(String actionId) async {
    _actionOuverte = null;
    _proposer(const []);
    _jeune(PocAssistantTextes.faitPasEncore);
    await _chercher(() {
      _ia(PocAssistantTextes.reponsePasEncore);
      _proposer([
        PocAssistantChoix(PocAssistantTextes.rappelDemain, PocAssistantGeste.rappelDemain, cible: actionId),
        PocAssistantChoix(PocAssistantTextes.rappelWeekEnd, PocAssistantGeste.rappelWeekEnd, cible: actionId),
        const PocAssistantChoix(PocAssistantTextes.rappelNon, PocAssistantGeste.rappelNon),
      ]);
    }, delai: delaiSuite);
  }

  /// L'action vient d'être retirée du plan, à la demande du jeune.
  Future<void> pasPourMoi(String actionId) async {
    _actionOuverte = null;
    if (_actionSuivie == actionId) _actionSuivie = null;
    _proposer(const []);
    _jeune(PocAssistantTextes.faitPasPourMoi);
    _ajouter(PocAssistantLigneSysteme(_id(), texte: PocAssistantTextes.actionRetiree, actionAnnulable: actionId));
    await _chercher(() {
      _ia(PocAssistantTextes.reponsePasPourMoi);
      _proposer(const [
        PocAssistantChoix(PocAssistantTextes.raisonDejaFait, PocAssistantGeste.raison),
        PocAssistantChoix(PocAssistantTextes.raisonPasConcerne, PocAssistantGeste.raison),
        PocAssistantChoix(PocAssistantTextes.raisonTropComplique, PocAssistantGeste.raison),
        PocAssistantChoix(PocAssistantTextes.raisonSansDire, PocAssistantGeste.raison),
      ]);
    }, delai: delaiSuite);
  }

  /// « Annuler » sur la ligne « Action retirée de ton plan » : l'action est revenue dans le plan.
  void retraitAnnule(PocAssistantLigneSysteme ligne) {
    final index = _fil.indexOf(ligne);
    if (index < 0) return;
    _fil[index] = PocAssistantLigneSysteme(_id(), texte: PocAssistantTextes.actionRemise);
    _proposer(const []);
    _ia(PocAssistantTextes.reponseRetraitAnnule);
    notifyListeners();
  }

  void serviceAjoute() {
    _ligne(PocAssistantTextes.actionAjoutee);
    _ia(PocAssistantTextes.reponseAjout);
    _motAccueil = PocAssistantTextes.ligneAjoute;
    notifyListeners();
  }

  void objectifAjoute(PocAssistantObjectifPropose objectif) {
    _objectifsRepondus[objectif.id] = true;
    _objectifsNouveaux.add(objectif.id);
    _ligne(PocAssistantTextes.objectifAjoute);
    _ia(PocAssistantTextes.reponseObjectifAjoute);
    _motAccueil = PocAssistantTextes.ligneAjoute;
    notifyListeners();
  }

  void objectifRefuse(PocAssistantObjectifPropose objectif) {
    _objectifsRepondus[objectif.id] = false;
    _jeune(PocAssistantTextes.nonMerci);
    _ia(PocAssistantTextes.reponseObjectifRefuse);
    notifyListeners();
  }

  void donnerAvis(int messageId, {required bool utile}) {
    if (_avis[messageId] == utile) {
      _avis.remove(messageId);
    } else {
      _avis[messageId] = utile;
    }
    notifyListeners();
  }

  void reglerRappelsAccueil(bool actifs) {
    _rappelsAccueil = actifs;
    if (!actifs && _pastilleAccueil) {
      _motAccueil = null;
      _pastilleAccueil = false;
    }
    notifyListeners();
  }

  void reglerRappelsNotification(bool actifs) {
    _rappelsNotification = actifs;
    if (!actifs) _notification = null;
    notifyListeners();
  }

  void simulerPanne(bool active) {
    _panneSimulee = active;
    notifyListeners();
  }

  /// Le fil repart de zéro ; le plan d'action, l'agenda et les réglages ne changent pas.
  void effacer() {
    _generation++;
    _viderLeFil();
    notifyListeners();
  }

  void notificationVue() {
    if (_notification == null) return;
    _notification = null;
    notifyListeners();
  }

  /// Démo : un jour passe. Rend faux si l'assistant n'a rien à rappeler ce jour-là. Au plus un rappel par jour :
  /// la reprise d'une action commencée, puis un objectif pas encore commencé, puis un événement.
  bool passerAuLendemain(PocAssistantContexte contexte) {
    _jour++;
    final relance = _relance ?? _prochaineRelance(contexte);
    _relance = relance;
    if (relance == null) {
      notifyListeners();
      return false;
    }
    final annonce = _annonce(relance, contexte);
    if (_rappelsAccueil) {
      _motAccueil = annonce.mot;
      _pastilleAccueil = true;
    }
    if (_rappelsNotification) _notification = annonce.notification;
    notifyListeners();
    return true;
  }

  void _viderLeFil() {
    _fil.clear();
    _avis.clear();
    _choix = const [];
    _titreChoix = null;
    _recherche = false;
    _motAccueil = null;
    _pastilleAccueil = false;
    _notification = null;
    _relance = null;
    _actionOuverte = null;
    _actionSuivie = null;
    _actionRegardee = null;
    _rappelDemande = false;
    _reprisesFaites.clear();
    _objectifsEcartes.clear();
    _objectifsProposes.clear();
    _evenementPropose = false;
    _toursAlbert.clear();
    _entretien = null;
    _attente = null;
  }

  int _id() => _prochainId++;

  /// Tout ce qui entre dans le fil se range sous le jour en cours : après « Passer au lendemain », le premier
  /// message ouvre un nouveau jour.
  void _ajouter(PocAssistantElement element) {
    _marquerLeJour();
    _fil.add(element);
  }

  void _marquerLeJour() {
    final dernier = _fil.whereType<PocAssistantJour>().lastOrNull;
    if (dernier == null || dernier.jour != _jour) _fil.add(PocAssistantJour(_id(), jour: _jour));
  }

  /// Rend l'identifiant du message, pour le marquer « non envoyé » si le serveur de l'essai ne répond pas.
  int _jeune(String texte) {
    final id = _id();
    _ajouter(PocAssistantMessageJeune(id, texte: texte, date: clock.now()));
    return id;
  }

  void _ia(String texte, {List<PocAssistantPiece> pieces = const [], bool parAlbert = false}) {
    _ajouter(PocAssistantMessageIa(_id(), texte: texte, date: clock.now(), pieces: pieces, parAlbert: parAlbert));
  }

  void _ligne(String texte, {bool information = false}) {
    _ajouter(PocAssistantLigneSysteme(_id(), texte: texte, information: information));
  }

  void _proposer(List<PocAssistantChoix> choix, {String? titre}) {
    _choix = choix;
    _titreChoix = choix.isEmpty ? null : titre;
  }

  Future<void> _chercher(void Function() reponse, {Duration? delai}) async {
    final generation = _generation;
    _recherche = true;
    notifyListeners();
    await Future<void>.delayed(delai ?? delaiReponse);
    // La conversation a été effacée, ou la démo relancée, pendant la recherche.
    if (generation != _generation) return;
    _recherche = false;
    reponse();
    notifyListeners();
  }

  Future<void> _repondreAuChoix(PocAssistantChoix choix, String reponse, {void Function()? puis}) {
    _proposer(const []);
    _jeune(choix.libelle);
    return _chercher(() {
      _ia(reponse);
      puis?.call();
    }, delai: delaiSuite);
  }

  void _saluer(PocAssistantContexte contexte) {
    _ia(PocAssistantTextes.bonjour(contexte.prenom));
    if (!albertActif) {
      _proposer(_departs(contexte), titre: PocAssistantTextes.ideesPlan);
      return;
    }
    _ligne(PocAssistantTextes.albertActive, information: true);
    // Essai « Albert » : l'avis sur un CV et l'entraînement à un entretien se proposent dès le bonjour.
    _proposer([..._departs(contexte), ..._choixCvEntretien], titre: PocAssistantTextes.ideesAlbert);
  }

  /// Essai « Albert » : la demande part au serveur, avec le profil du jeune et les derniers échanges avec Albert.
  /// Sans réponse (serveur éteint, Albert indisponible, réponse illisible), le message reste « non envoyé ».
  Future<void> _demanderAAlbert(String demande, int messageId, PocAssistantContexte contexte) async {
    final client = _albert;
    if (client == null) return;
    final generation = _generation;
    _recherche = true;
    notifyListeners();
    PocAssistantAlbertReponse? reponse;
    try {
      reponse = await client.demander(profil: contexte.profil, historique: List.of(_toursAlbert), message: demande);
    } catch (_) {
      reponse = null;
    }
    // La conversation a été effacée, ou la démo relancée, pendant l'attente.
    if (generation != _generation) return;
    _recherche = false;
    if (reponse == null) {
      _signalerLaPanne(messageId, demande);
    } else {
      _afficherAlbert(reponse, demande, contexte);
    }
    notifyListeners();
  }

  /// L'alerte se place juste sous le message (ou la photo) resté sans réponse : « Réessayer » le renvoie.
  void _signalerLaPanne(int messageId, String demande, {Uint8List? photo}) {
    final index = _fil.indexWhere((element) => element.id == messageId);
    final nonEnvoye = switch (index < 0 ? null : _fil[index]) {
      PocAssistantMessageJeune(:final id, :final texte, :final date) => PocAssistantMessageJeune(
        id,
        texte: texte,
        date: date,
        nonEnvoye: true,
      ),
      PocAssistantPhotoJeune(:final id, :final image, :final date) => PocAssistantPhotoJeune(
        id,
        image: image,
        date: date,
        nonEnvoye: true,
      ),
      _ => null,
    };
    if (nonEnvoye == null) return;
    _fil[index] = nonEnvoye;
    _fil.insert(index + 1, PocAssistantPanne(_id(), demande: demande, photo: photo));
  }

  /// Ce qui est renvoyé au serveur comme contexte : les derniers échanges avec Albert, et rien d'autre.
  void _retenirPourAlbert(String jeune, String assistant) {
    _toursAlbert
      ..add(PocAssistantAlbertTour.jeune(jeune))
      ..add(PocAssistantAlbertTour.assistant(assistant));
    if (_toursAlbert.length > _toursAlbertAuPlus) {
      _toursAlbert.removeRange(0, _toursAlbert.length - _toursAlbertAuPlus);
    }
  }

  /// Deux lignes du référentiel qui mènent à la même action du plan ne font qu'une carte.
  Iterable<PocAssistantService> _servicesDe(List<PocAssistantAlbertCarte> cartes, PocAssistantContexte contexte) {
    final services = <String, PocAssistantService>{};
    for (final carte in cartes) {
      final service = _serviceDe(carte, contexte);
      services.putIfAbsent(service.id, () => service);
    }
    return services.values;
  }

  void _afficherAlbert(PocAssistantAlbertReponse reponse, String demande, PocAssistantContexte contexte) {
    // Le message de sécurité reste celui de l'app : ni le serveur ni Albert ne le rédigent.
    if (reponse.categorie == PocAssistantAlbertCategorie.detresse) {
      _ajouter(PocAssistantMessageSecurite(_id(), date: clock.now()));
      return;
    }
    _retenirPourAlbert(demande, reponse.texte);
    final recherche = reponse.recherche;
    _ia(
      reponse.texte,
      parAlbert: true,
      pieces: [
        if (recherche != null) ...[
          for (final evenement in _evenementsPour(recherche, demande)) PocAssistantPieceEvenement(evenement),
          PocAssistantPieceRecherche(recherche),
        ],
        for (final service in _servicesDe(reponse.cartes, contexte)) PocAssistantPieceService(service),
      ],
    );
    switch (reponse.categorie) {
      case PocAssistantAlbertCategorie.rienTrouve:
        _proposer(const [
          PocAssistantChoix(PocAssistantTextes.ecrireConseiller, PocAssistantGeste.ecrireConseiller),
          PocAssistantChoix(PocAssistantTextes.autreQuestion, PocAssistantGeste.autreQuestion),
        ]);
      case PocAssistantAlbertCategorie.horsSujet:
        _proposer(_departs(contexte).take(3).toList());
      case PocAssistantAlbertCategorie.salutation:
        _proposer(_departs(contexte));
      case PocAssistantAlbertCategorie.cvEntretien:
        // Le jeune parle de son CV ou d'un entretien : l'assistant propose de regarder l'un, ou de s'entraîner à
        // l'autre.
        _proposer(_choixCvEntretien);
      case PocAssistantAlbertCategorie.services ||
          PocAssistantAlbertCategorie.recherche ||
          PocAssistantAlbertCategorie.precision ||
          PocAssistantAlbertCategorie.detresse:
        break;
    }
  }

  /// La carte suit le plan du jeune quand la ligne du référentiel y est déjà (« Dans ton plan », « Fait »), ou
  /// quand il l'en a retirée. Sinon, c'est une action qu'il peut ajouter à son plan.
  PocAssistantService _serviceDe(PocAssistantAlbertCarte carte, PocAssistantContexte contexte) {
    final libelle = _normaliser(carte.libelle);
    for (final objectif in contexte.plan?.objectives ?? const <ActionPlanObjective>[]) {
      for (final action in objectif.actions) {
        if (action.idSolution == carte.id || _normaliser(action.label) == libelle) {
          return PocAssistantService.depuisAction(action);
        }
      }
    }
    for (final service in _donnees.catalogue.values) {
      if (_normaliser(service.libelle) == libelle) return service;
    }
    return PocAssistantService(
      id: '$pocAssistantPrefixeAlbert${carte.id}',
      libelle: carte.libelle,
      type: carte.type,
      nomService: carte.nomService,
      url: carte.url,
      ecran: carte.ecran,
      idReferentiel: carte.id,
      theme: carte.theme,
      titreObjectif: carte.titreObjectif,
    );
  }

  /// Démo : deux événements du jeu de démonstration qui collent à la recherche comprise par Albert. Ce jeu ne
  /// contient que des événements autour de Lille et en ligne : ailleurs, seule la carte de la recherche s'affiche.
  /// Avec un vrai compte, c'est le serveur qui lancerait la recherche.
  List<PocAssistantEvenement> _evenementsPour(PocAssistantRechercheComprise recherche, String demande) {
    if (recherche.type != PocAssistantTypeRecherche.evenements) return const [];
    final commune = _normaliser(recherche.commune).trim();
    if (commune.isNotEmpty && commune != 'lille') return const [];
    final mots = [
      for (final mot in _normaliser(recherche.motsCles).trim().split(' '))
        if (mot.length >= 2 && !_motsSansSens.contains(mot)) mot,
    ];
    // « Y a des job dating ? » : le type d'événement nommé par le jeune compte, même sans mot-clé.
    final demandeNormalisee = _normaliser(demande);
    final typesDemandes = {
      for (final demo in _donnees.evenements)
        if (demandeNormalisee.contains(_normaliser(demo.type).trimRight())) demo.type,
    };
    // Tous les mots de la recherche doivent se retrouver dans le type ou le titre de l'événement.
    bool colle(PocAssistantEvenementDeDemo demo) {
      if (typesDemandes.isNotEmpty && !typesDemandes.contains(demo.type)) return false;
      final texte = _normaliser('${demo.type} ${demo.evenement.titre}');
      return mots.every((mot) => texte.contains(' $mot'));
    }

    final retenus = [
      for (final demo in _donnees.evenements)
        if ((demo.evenement.aDistance || (demo.enPhysique && demo.distanceKm <= 30)) && colle(demo)) demo,
    ];
    // Près de chez lui d'abord, puis en ligne ; les plus proches dans le temps en premier.
    retenus.sort((a, b) {
      if (a.enPhysique != b.enPhysique) return a.enPhysique ? -1 : 1;
      return a.evenement.debut.compareTo(b.evenement.debut);
    });
    return [for (final demo in retenus.take(2)) demo.evenement];
  }

  /// Premières demandes proposées : une par objectif du plan (quatre au plus), puis le point sur le plan.
  List<PocAssistantChoix> _departs(PocAssistantContexte contexte) {
    const demandeParTheme = {
      'PAS_DE_PERMIS': PocAssistantTextes.demandePermis,
      'DECOUVRIR_METIERS': PocAssistantTextes.demandeMetier,
      'ENGAGER': PocAssistantTextes.demandeBenevolat,
      'FIN_DE_MOIS': PocAssistantTextes.demandeFinDeMois,
      'SANTE': PocAssistantTextes.demandeSante,
    };
    final themes = {for (final objectif in contexte.plan?.objectives ?? const <ActionPlanObjective>[]) objectif.theme};
    final demandes = [
      for (final entree in demandeParTheme.entries)
        if (themes.contains(entree.key)) entree.value,
    ];
    return [
      for (final demande in demandes.take(4)) PocAssistantChoix(demande, PocAssistantGeste.demander),
      if (themes.isNotEmpty) const PocAssistantChoix(PocAssistantTextes.demandeBilan, PocAssistantGeste.demander),
      if (themes.isEmpty) ...const [
        PocAssistantChoix(PocAssistantTextes.vagueMetier, PocAssistantGeste.demander),
        PocAssistantChoix(PocAssistantTextes.vagueFormer, PocAssistantGeste.demander),
        PocAssistantChoix(PocAssistantTextes.vagueArgent, PocAssistantGeste.demander),
      ],
    ];
  }

  void _repondre(PocAssistantIntention intention, PocAssistantContexte contexte) {
    switch (intention) {
      case PocAssistantIntention.permis:
        _repondreActions(
          contexte,
          intro: PocAssistantTextes.introPermis,
          ids: const ['demo-tache-178', 'demo-tache-181'],
          theme: 'PAS_DE_PERMIS',
        );
      case PocAssistantIntention.metier:
        // POC parcours métiers (maquette A-Assistant) : la tuile du test, plutôt que des actions du plan.
        _ia(ParcoursMetiersTextes.assistantReponse, pieces: const [PocAssistantPieceTestMetiers()]);
        _proposer(const [
          PocAssistantChoix(PocAssistantTextes.plusTard, PocAssistantGeste.plusTard),
          PocAssistantChoix(ParcoursMetiersTextes.introMetierEnTete, PocAssistantGeste.metierEnTete),
        ]);
      case PocAssistantIntention.benevolat:
        _repondreActions(
          contexte,
          intro: PocAssistantTextes.introBenevolat,
          ids: const ['demo-tache-127', 'demo-tache-124'],
          theme: 'ENGAGER',
        );
      case PocAssistantIntention.finDeMois:
        // POC Aides Jeunes : le simulateur d'aides d'abord (il s'ouvre dans l'app), puis les Restos du cœur. Le lien des
        // épiceries solidaires (demo-tache-205, episol.net) ne répond plus.
        _repondreActions(
          contexte,
          intro: PocAssistantTextes.introFinDeMois,
          ids: const ['demo-tache-204', 'demo-tache-207'],
          theme: 'FIN_DE_MOIS',
        );
      case PocAssistantIntention.sante:
        _repondreActions(
          contexte,
          intro: PocAssistantTextes.introSante,
          ids: const ['demo-tache-221', 'demo-tache-218'],
          theme: 'SANTE',
        );
      case PocAssistantIntention.formation:
        _repondreActions(
          contexte,
          intro: PocAssistantTextes.introFormation,
          ids: const ['demo-tache-31', 'demo-tache-32'],
        );
      case PocAssistantIntention.immersion:
        _repondreService(contexte, 'demo-tache-30', PocAssistantTextes.ecranApp);
      case PocAssistantIntention.sma:
        _repondreService(contexte, pocAssistantSmvId, PocAssistantTextes.nonEligible);
      case PocAssistantIntention.smv:
        _repondreService(contexte, pocAssistantSmvId, PocAssistantTextes.smv);
      case PocAssistantIntention.emploi:
        _repondreEmploi(contexte);
      case PocAssistantIntention.bilan:
        _repondreBilan(contexte);
      case PocAssistantIntention.vague:
        _ia(PocAssistantTextes.vague);
        _proposer(const [
          PocAssistantChoix(PocAssistantTextes.vagueMetier, PocAssistantGeste.demander),
          PocAssistantChoix(PocAssistantTextes.vagueFormer, PocAssistantGeste.demander),
          PocAssistantChoix(PocAssistantTextes.vagueArgent, PocAssistantGeste.demander),
          PocAssistantChoix(PocAssistantTextes.autreChose, PocAssistantGeste.autreChose),
        ]);
      case PocAssistantIntention.horsSujet:
        _ia(PocAssistantTextes.horsSujet);
        _proposer(_departs(contexte).take(3).toList());
      case PocAssistantIntention.salut:
        _ia(PocAssistantTextes.salut(contexte.prenom));
        _proposer(_departs(contexte));
      case PocAssistantIntention.merci:
        _ia(PocAssistantTextes.merci);
      case PocAssistantIntention.rien || PocAssistantIntention.detresse:
        _repondreRien();
    }
  }

  void _repondreRien() {
    _ia(PocAssistantTextes.rien);
    _proposer(const [
      PocAssistantChoix(PocAssistantTextes.ecrireConseiller, PocAssistantGeste.ecrireConseiller),
      PocAssistantChoix(PocAssistantTextes.autreQuestion, PocAssistantGeste.autreQuestion),
    ]);
  }

  /// Deux actions au plus : celles du sujet encore à faire dans le plan ; sinon celles que le jeune avait retirées
  /// et qu'il peut y remettre. L'assistant ne cite jamais un service qu'il ne connaît pas.
  void _repondreActions(
    PocAssistantContexte contexte, {
    required String intro,
    required List<String> ids,
    String? theme,
  }) {
    final aFaire = <ActionPlanAction>[
      for (final id in ids)
        if (contexte.action(id) case final action? when !action.done) action,
    ];
    final objectif = theme == null ? null : contexte.objectifDuTheme(theme);
    for (final action in objectif?.actions ?? const <ActionPlanAction>[]) {
      if (aFaire.length >= 2) break;
      if (!action.done && !aFaire.contains(action)) aFaire.add(action);
    }
    if (aFaire.isNotEmpty) {
      _ia(
        '$intro ${PocAssistantTextes.actionsDuPlan(aFaire.length)}',
        pieces: [for (final action in aFaire) PocAssistantPieceService(PocAssistantService.depuisAction(action))],
      );
      return;
    }
    if (objectif != null || ids.any((id) => contexte.action(id) != null)) {
      _ia(PocAssistantTextes.toutEstFait);
      return;
    }
    final retirees = [for (final id in ids) ?_donnees.catalogue[id]];
    if (retirees.isEmpty) {
      _repondreRien();
      return;
    }
    _ia(
      '$intro ${PocAssistantTextes.actionsAAjouter(retirees.length)}',
      pieces: [for (final service in retirees) PocAssistantPieceService(service)],
    );
  }

  void _repondreService(PocAssistantContexte contexte, String id, String texte) {
    final action = contexte.action(id);
    final service = action != null ? PocAssistantService.depuisAction(action) : _donnees.catalogue[id];
    _ia(texte, pieces: [if (service != null) PocAssistantPieceService(service)]);
  }

  void _repondreEmploi(PocAssistantContexte contexte) {
    final offres = _donnees.offres;
    if (offres.length == 2) {
      _ia(PocAssistantTextes.offres, pieces: [PocAssistantPieceOffres(offres)]);
      return;
    }
    final objectif = contexte.objectifDuTheme('EMPLOI');
    final suivante = objectif == null ? null : _premiereAFaire(objectif);
    if (suivante == null) {
      _repondreRien();
      return;
    }
    _ia(
      PocAssistantTextes.laSuiteGenerique,
      pieces: [PocAssistantPieceService(PocAssistantService.depuisAction(suivante))],
    );
  }

  bool _doitProposerLObjectifEmploi(PocAssistantContexte contexte) {
    return contexte.plan != null &&
        contexte.objectifDuTheme('EMPLOI') == null &&
        !_objectifsProposes.contains(pocAssistantObjectifEmploiId);
  }

  void _repondreBilan(PocAssistantContexte contexte) {
    final objectifs = contexte.plan?.objectives ?? const <ActionPlanObjective>[];
    if (objectifs.isEmpty) {
      _ia(PocAssistantTextes.bilanSansPlan);
      return;
    }
    final faites = objectifs.fold(0, (somme, objectif) => somme + objectif.doneCount);
    final total = objectifs.fold(0, (somme, objectif) => somme + objectif.totalCount);
    _ia(
      PocAssistantTextes.bilan(faites, total),
      pieces: [for (final objectif in objectifs) PocAssistantPieceProgression.de(objectif)],
    );
    if (faites < total) {
      _proposer(const [PocAssistantChoix(PocAssistantTextes.queFaireEnsuite, PocAssistantGeste.suite)]);
    }
  }

  /// L'action gardée pour la suite si elle reste à faire ; sinon la première à faire de l'objectif le plus avancé.
  void _repondreLaSuite(PocAssistantContexte contexte) {
    final gardee = _actionSuivie == null ? null : contexte.action(_actionSuivie!);
    ActionPlanAction? suivante = gardee != null && !gardee.done ? gardee : null;
    if (suivante == null) {
      final enCours = [
        for (final objectif in contexte.plan?.objectives ?? const <ActionPlanObjective>[])
          if (!objectif.isComplete) objectif,
      ]..sort((a, b) => b.doneCount.compareTo(a.doneCount));
      suivante = enCours.isEmpty ? null : _premiereAFaire(enCours.first);
    }
    if (suivante == null) {
      _ia(PocAssistantTextes.toutEstFait);
      return;
    }
    final objectif = contexte.objectifDe(suivante.id);
    _ia(
      PocAssistantTextes.laSuiteGenerique,
      pieces: [
        if (objectif != null) PocAssistantPieceProgression.de(objectif),
        PocAssistantPieceService(PocAssistantService.depuisAction(suivante)),
      ],
    );
  }

  ActionPlanAction? _premiereAFaire(ActionPlanObjective objectif) {
    for (final action in objectif.actions) {
      if (!action.done) return action;
    }
    return null;
  }

  _Relance? _prochaineRelance(PocAssistantContexte contexte) {
    final suivie = _actionSuivie == null ? null : contexte.action(_actionSuivie!);
    if (suivie != null && !suivie.done && !_reprisesFaites.contains(suivie.id)) {
      return _Relance(_TypeRelance.reprise, cible: suivie.id, rappel: _rappelDemande);
    }
    final pasCommence = _objectifPasCommence(contexte);
    if (pasCommence != null) return _Relance(_TypeRelance.fil, cible: pasCommence.id);
    final permis = contexte.objectifDuTheme('PAS_DE_PERMIS');
    if (!_evenementPropose && _donnees.evenement != null && permis != null && !permis.isComplete) {
      return _Relance(_TypeRelance.evenement, cible: permis.id);
    }
    return null;
  }

  ActionPlanObjective? _objectifPasCommence(PocAssistantContexte contexte) {
    for (final objectif in contexte.plan?.objectives ?? const <ActionPlanObjective>[]) {
      final dejaVu = _objectifsEcartes.contains(objectif.id) || _objectifsProposes.contains(objectif.id);
      if (objectif.doneCount == 0 && objectif.totalCount > 0 && !dejaVu && !estNouveau(objectif.id)) {
        // POC Aides Jeunes : le simulateur arrive quand le jeune parle d'argent, jamais par un rappel ni une
        // notification. Un objectif qui commencerait par lui n'est pas relancé.
        final premiere = _premiereDuFil(objectif);
        if (premiere != null && pocEstLaTacheAidesJeunes(premiere)) continue;
        return objectif;
      }
    }
    return null;
  }

  /// L'objectif dont l'assistant dit qu'il « avance » : celui de la dernière action regardée, sinon le plus avancé.
  ActionPlanObjective? _objectifQuiAvance(PocAssistantContexte contexte) {
    final dernier = _actionRegardee == null ? null : contexte.objectifDe(_actionRegardee!);
    if (dernier != null && dernier.doneCount > 0) return dernier;
    ActionPlanObjective? plusAvance;
    for (final objectif in contexte.plan?.objectives ?? const <ActionPlanObjective>[]) {
      if (objectif.doneCount > (plusAvance?.doneCount ?? 0)) plusAvance = objectif;
    }
    return plusAvance;
  }

  ({String mot, PocAssistantNotification notification}) _annonce(_Relance relance, PocAssistantContexte contexte) {
    final objectif = switch (relance.type) {
      _TypeRelance.reprise => relance.cible == null ? null : contexte.objectifDe(relance.cible!),
      _TypeRelance.fil ||
      _TypeRelance.evenement => relance.cible == null ? null : contexte.plan?.findObjective(relance.cible!),
    };
    final nomCourt = PocAssistantTextes.nomCourt(objectif?.theme ?? '', objectif?.title ?? '');
    switch (relance.type) {
      case _TypeRelance.reprise:
        final regarde = PocAssistantTextes.regarde[_actionRegardee];
        return (
          mot: PocAssistantTextes.ligneReprise(nomCourt),
          notification: PocAssistantNotification(
            titre: PocAssistantTextes.notificationRepriseTitre(nomCourt),
            corps: regarde != null && !relance.rappel
                ? PocAssistantTextes.notificationRepriseCorps(regarde)
                : PocAssistantTextes.notificationRepriseCorpsGenerique,
          ),
        );
      case _TypeRelance.fil:
        return (
          mot: PocAssistantTextes.ligneFil(nomCourt),
          notification: PocAssistantNotification(
            titre: PocAssistantTextes.notificationFilTitre(nomCourt),
            corps: PocAssistantTextes.notificationFilCorps,
          ),
        );
      case _TypeRelance.evenement:
        return (
          mot: PocAssistantTextes.ligneEvenement(nomCourt),
          notification: PocAssistantNotification(
            titre: PocAssistantTextes.notificationEvenementTitre(nomCourt),
            corps: PocAssistantTextes.notificationEvenementCorps,
          ),
        );
    }
  }

  void _ajouterRelance(_Relance relance, PocAssistantContexte contexte) {
    switch (relance.type) {
      case _TypeRelance.reprise:
        final action = relance.cible == null ? null : contexte.action(relance.cible!);
        if (action == null) return;
        _nouveauJour();
        _reprisesFaites.add(action.id);
        final objectif = contexte.objectifDe(action.id);
        final regarde = PocAssistantTextes.regarde[_actionRegardee];
        final suite = PocAssistantTextes.suite[action.id];
        final texte = relance.rappel
            ? PocAssistantTextes.repriseRappel(contexte.prenom)
            : regarde != null && suite != null
            ? PocAssistantTextes.repriseApresAction(contexte.prenom, regarde, suite)
            : PocAssistantTextes.repriseApresActionGenerique(contexte.prenom, objectif?.title ?? '');
        _ia(
          texte,
          pieces: [
            if (objectif != null) PocAssistantPieceProgression.de(objectif),
            PocAssistantPieceService(PocAssistantService.depuisAction(action)),
          ],
        );
        _proposer([
          PocAssistantChoix(PocAssistantTextes.dejaFait, PocAssistantGeste.dejaFait, cible: action.id),
          const PocAssistantChoix(PocAssistantTextes.plusTard, PocAssistantGeste.plusTard),
        ]);
      case _TypeRelance.fil:
        final objectif = relance.cible == null ? null : contexte.plan?.findObjective(relance.cible!);
        final premiere = objectif == null ? null : _premiereDuFil(objectif);
        if (objectif == null || premiere == null) return;
        _nouveauJour();
        _objectifsProposes.add(objectif.id);
        final avance = _objectifQuiAvance(contexte);
        _ia(
          PocAssistantTextes.fil(
            contexte.prenom,
            avance == null
                ? ''
                : PocAssistantTextes.filAvance(
                    PocAssistantTextes.nomCourt(avance.theme, avance.title),
                    avance.doneCount,
                    avance.totalCount,
                  ),
            objectif.title,
          ),
          pieces: [PocAssistantPieceService(PocAssistantService.depuisAction(premiere))],
        );
        _proposer([
          const PocAssistantChoix(PocAssistantTextes.pasMaintenant, PocAssistantGeste.pasMaintenant),
          PocAssistantChoix(PocAssistantTextes.plusDActualite, PocAssistantGeste.plusDActualite, cible: objectif.id),
        ]);
      case _TypeRelance.evenement:
        final evenement = _donnees.evenement;
        final objectif = relance.cible == null ? null : contexte.plan?.findObjective(relance.cible!);
        if (evenement == null || objectif == null) return;
        _nouveauJour();
        _evenementPropose = true;
        _ia(
          PocAssistantTextes.evenement(PocAssistantTextes.nomCourt(objectif.theme, objectif.title)),
          pieces: [PocAssistantPieceEvenement(evenement)],
        );
        _proposer([
          PocAssistantChoix(PocAssistantTextes.evenementOui, PocAssistantGeste.evenementOui, cible: evenement.id),
          const PocAssistantChoix(PocAssistantTextes.evenementNon, PocAssistantGeste.evenementNon),
        ]);
    }
  }

  /// Une relance ouvre un nouveau jour dans le fil, et remplace les réponses rapides de la veille.
  void _nouveauJour() {
    _proposer(const []);
    _marquerLeJour();
  }

  /// Pour un objectif pas commencé, l'assistant propose d'abord une démarche concrète : un lien plutôt qu'un conseil.
  ActionPlanAction? _premiereDuFil(ActionPlanObjective objectif) {
    const preferees = {'demo-tache-221'};
    final aFaire = [
      for (final action in objectif.actions)
        if (!action.done) action,
    ];
    for (final action in aFaire) {
      if (preferees.contains(action.id)) return action;
    }
    for (final action in aFaire) {
      if (action.kind != ActionPlanActionKind.advice) return action;
    }
    return aFaire.isEmpty ? null : aFaire.first;
  }
}
