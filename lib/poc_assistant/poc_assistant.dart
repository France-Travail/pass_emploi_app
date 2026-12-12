import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart' show actionPlanEmojiForTheme;
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_albert.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_photo.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';

// Depuis le 11/12/2026, l'assistant s'appelle « Lumo » (maquettes de la designer, Figma POC-DSFR 430:26975) : il a
// son onglet, propose ses rappels après la première réponse, écrit ses rappels dans le fil, accueille le jeune qui
// revient avec quelques suggestions « Pour toi », et efface la conversation chaque jour.
//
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
  alternance,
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
  // Lumo (maquette A3) : une demande d'alternance reçoit une recherche préparée. Avant l'emploi : « une offre en
  // alternance » parle d'alternance.
  PocAssistantIntention.alternance: [' alternance', ' apprentissage', ' apprenti '],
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
  PocAssistantIntention.formation: [' me former', ' formation', ' diplome'],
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

enum _TypeRelance { reprise, candidature, offres, fil, evenement }

/// Comment la page montre les réponses rapides sous le fil.
enum PocAssistantPresentationChoix {
  /// Des tags à toucher (cas général).
  tags,

  /// Les « options de question » du bonjour (maquette O2) : une ligne colorée par question, puis les tags en plus.
  options,

  /// Sous le titre « Pose ta question », avec « Besoin d'une personne ? » (maquette A1).
  poseTaQuestion,
}

/// Démo : pourquoi « Passer au lendemain » n'a amené aucun rappel.
enum PocAssistantLendemain {
  /// Un rappel attend le jeune.
  rappel,

  /// Lumo n'a rien à rappeler ce jour-là.
  rien,

  /// Le jeune n'a pas activé les rappels.
  rappelsCoupes,

  /// Lumo a déjà écrit autant de fois que le jeune l'accepte cette semaine.
  limiteAtteinte,
}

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
  PocAssistantChoix(PocAssistantTextes.cvChoix, PocAssistantGeste.avisCv, emoji: '📄'),
  PocAssistantChoix(PocAssistantTextes.entretienChoix, PocAssistantGeste.entretien, emoji: '🎤'),
];

const _choixArretEntretien = [
  PocAssistantChoix(PocAssistantTextes.entretienArreter, PocAssistantGeste.arreterEntretien),
];

/// Lumo : au plus deux jours avec un rappel par semaine (« Je t'écris au maximum 2 fois par semaine. »). Le jeune
/// peut descendre à un seul, dans les réglages.
const pocAssistantRappelsParSemaineAuPlus = 2;
const _joursDUneSemaine = 7;
// « Plus tard » sur le rappel d'une candidature : Lumo en reparle après quelques jours.
const _joursAvantDeReparlerDeLaCandidature = 3;
const _questionsAuPlus = 4;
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
  // Lumo : les rappels sont coupés tant que le jeune ne les a pas acceptés (maquette O3) ou réglés.
  bool _rappelsAccueil = false;
  bool _rappelsNotification = false;
  bool _panneSimulee = false;
  int _jour = 0;

  final _fil = <PocAssistantElement>[];
  final _avis = <int, bool>{};
  List<PocAssistantChoix> _choix = const [];
  List<PocAssistantChoix> _choixEnPlus = const [];
  PocAssistantPresentationChoix _presentationChoix = PocAssistantPresentationChoix.tags;
  String? _titreChoix;
  String? _indiceChoix;
  bool _aideHumaine = false;
  bool _recherche = false;

  // Lumo : la proposition de rappels arrive une fois, après la première réponse ; null = pas encore de réponse.
  bool _rappelsProposes = false;
  bool? _rappelsRepondus;
  int _rappelsParSemaine = pocAssistantRappelsParSemaineAuPlus;
  // Vrai dès que le jeune a déjà eu une conversation : la suivante s'ouvre sur « Pour toi », plus sur le bonjour.
  bool _dejaVenu = false;
  // Le jour (calendrier) du premier message du fil : la conversation s'efface quand il change.
  DateTime? _dateDuFil;
  // Le scénario de la démo : une candidature sans réponse, de nouvelles offres.
  bool _relanceFaite = false;
  // Le rappel de la candidature ne revient pas de lui-même : seulement si le jeune a répondu « Plus tard ».
  bool _candidatureRappelee = false;
  int? _candidatureReporteeAu;
  bool _rappelDeCandidatureDuJour = false;
  bool _offresProposees = false;
  bool _offresEcartees = false;
  bool _evenementEcarte = false;
  final _suggestionsEcartees = <PocAssistantTypeSuggestion>{};
  // Les jours de la démo où Lumo a écrit un rappel : pas plus de [_rappelsParSemaine] sur sept jours.
  final _joursDeRappel = <int>[];
  PocAssistantLendemain _dernierLendemain = PocAssistantLendemain.rien;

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
      List<PocAssistantChoix> sansAlbert(List<PocAssistantChoix> choix) => [
        for (final proposition in choix)
          if (!_gestesDAlbert.contains(proposition.geste)) proposition,
      ];
      _proposer(
        sansAlbert(_choix),
        titre: _titreChoix,
        presentation: _presentationChoix,
        enPlus: sansAlbert(_choixEnPlus),
        indice: _indiceChoix,
        aideHumaine: _aideHumaine,
      );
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

  /// Lumo : un second groupe de tags. Sous les « options de question » du bonjour (l'avis sur un CV, l'entretien),
  /// ou sous la phrase [indiceChoix] d'un rappel (d'autres questions à poser).
  List<PocAssistantChoix> get choixEnPlus => _choixEnPlus;

  PocAssistantPresentationChoix get presentationChoix => _presentationChoix;

  String? get titreChoix => _titreChoix;

  /// Lumo : la phrase discrète qui accompagne les réponses rapides (« Tu peux aussi écrire ou dicter ta question en
  /// bas. »).
  String? get indiceChoix => _indiceChoix;

  /// Lumo : vrai quand « Besoin d'une personne ? Écrire à mon conseiller » ferme les réponses rapides (maquette B1).
  bool get aideHumaine => _aideHumaine;

  /// Lumo : null tant que le jeune n'a pas répondu à la proposition de rappels ; ensuite vrai (activés) ou faux.
  bool? get rappelsRepondus => _rappelsRepondus;

  /// Lumo : le nombre de jours par semaine où il peut écrire un rappel (1 ou 2).
  int get rappelsParSemaine => _rappelsParSemaine;

  /// La candidature sans réponse du scénario de la démo, tant que Lumo n'a pas préparé la relance. Elle vieillit avec
  /// les jours de la démo : dix jours au premier lendemain, comme sur la maquette.
  PocAssistantCandidature? get candidatureARelancer {
    if (_relanceFaite) return null;
    const demo = pocAssistantCandidatureDeDemo;
    return PocAssistantCandidature(entreprise: demo.entreprise, poste: demo.poste, jours: demo.jours + _jour - 1);
  }

  bool get recherche => _recherche;

  /// Lumo (maquette R1) : ce que dit la tuile « Un rappel de Lumo » de l'accueil ; null quand aucun rappel n'attend.
  String? get motAccueil => _pastilleAccueil ? _motAccueil : null;

  /// Vrai quand un rappel attend le jeune : la tuile de l'accueil et la pastille de l'onglet Lumo s'affichent.
  bool get pastilleAccueil => _pastilleAccueil;

  /// Démo : ce qu'a donné le dernier « Passer au lendemain ».
  PocAssistantLendemain get dernierLendemain => _dernierLendemain;

  /// Vrai dès que le jeune a écrit ou que Lumo a répondu : l'en-tête propose alors « Nouvelle conversation ».
  bool get conversationCommencee => _fil.any(
    (element) => switch (element) {
      PocAssistantMessageJeune() || PocAssistantPhotoJeune() || PocAssistantMessageSecurite() => true,
      PocAssistantMessageIa(:final humeur) => humeur != LumoHumeur.bonjour,
      _ => false,
    },
  );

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
    _rappelsAccueil = false;
    _rappelsNotification = false;
    _rappelsParSemaine = pocAssistantRappelsParSemaineAuPlus;
    _panneSimulee = false;
    _albertActif = true;
    _jour = 0;
    _objectifsRepondus.clear();
    _objectifsNouveaux.clear();
    _effacerLesMessages();
    _oublierLesRappels();
    _dejaVenu = false;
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

  /// La conversation s'affiche. Le rappel du jour s'il y en a un ; sinon le bonjour de la première fois, ou « Pour
  /// toi » quand le jeune revient. Un fil commencé un autre jour est d'abord effacé (« Rien n'est gardé »).
  void ouvrir(PocAssistantContexte contexte) {
    final date = _dateDuFil;
    if (_fil.isNotEmpty && date != null && !_memeJour(date, clock.now())) {
      _generation++;
      _effacerLesMessages();
    }
    final relance = _relance;
    if (relance != null) {
      _relance = null;
      _ajouterRelance(relance, contexte);
    }
    if (_fil.isEmpty) {
      if (_dejaVenu) {
        _accueillir(contexte);
      } else {
        _saluer(contexte);
      }
    }
    _motAccueil = null;
    _pastilleAccueil = false;
    _notification = null;
    notifyListeners();
  }

  static bool _memeJour(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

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
      await _proposerLesRappels(generation);
      return;
    }
    await _chercher(() {
      _repondre(intention, contexte, demande: demande);
      _proposerLesSuites(_suitesDeLaDemo(demande, contexte));
    });
    if (generation != _generation) return;
    if (intention == PocAssistantIntention.emploi && _doitProposerLObjectifEmploi(contexte)) {
      _objectifsProposes.add(pocAssistantObjectifEmploiId);
      // La carte qui arrive attend une réponse du jeune : « Pour aller plus loin » lui laisse la place.
      _proposer(const []);
      await _chercher(() {
        final objectif = _donnees.objectifEmploi;
        _ia(PocAssistantTextes.objectifAbsent(objectif.titre), pieces: [PocAssistantPieceObjectif(objectif)]);
      }, delai: delaiSuite);
      return;
    }
    await _proposerLesRappels(generation);
  }

  /// Lumo (maquette A3) : « Pour aller plus loin », sous une réponse qui propose quelque chose, quand rien d'autre
  /// n'attend déjà une réponse du jeune.
  void _proposerLesSuites(List<String> suites, {bool memeSansCarte = false}) {
    final derniere = _fil.whereType<PocAssistantMessageIa>().lastOrNull;
    if (_choix.isNotEmpty || suites.isEmpty || derniere == null) return;
    if (derniere.pieces.isEmpty && !memeSansCarte) return;
    _proposer([
      for (final suite in suites.take(3)) PocAssistantChoix(suite, PocAssistantGeste.demander),
    ], titre: PocAssistantTextes.pourAllerPlusLoin);
  }

  /// Démo sans Albert : les suites sont d'autres demandes que le plan du jeune inspire.
  List<String> _suitesDeLaDemo(String demande, PocAssistantContexte contexte) {
    final dite = _normaliser(demande);
    return [
      for (final depart in _departs(contexte))
        if (_normaliser(depart.libelle) != dite) depart.libelle,
    ].take(2).toList();
  }

  /// Lumo (maquette O3) : après la première réponse qui propose quelque chose, il propose ses rappels. Une seule fois,
  /// jamais si le jeune les a déjà activés dans les réglages, et pas quand la réponse attend déjà un choix du jeune.
  Future<void> _proposerLesRappels(int generation) async {
    if (generation != _generation || _rappelsProposes || _rappelsRepondus != null || _rappelsAccueil) return;
    if (_entretien != null || _recherche) return;
    if (_choix.isNotEmpty && _titreChoix != PocAssistantTextes.pourAllerPlusLoin) return;
    final dernier = _fil.lastOrNull;
    if (dernier is! PocAssistantMessageIa || dernier.pieces.isEmpty) return;
    if (dernier.pieces.any((piece) => piece is PocAssistantPieceObjectif || piece is PocAssistantPieceQuestion)) return;
    _rappelsProposes = true;
    _proposer(const []);
    await _chercher(() {
      _ia(PocAssistantTextes.rappelsProposition, pieces: const [PocAssistantPieceRappels()]);
    }, delai: delaiSuite);
  }

  /// Lumo (maquettes O3 et O4) : le jeune répond à la proposition de rappels.
  Future<void> repondreAuxRappels({required bool oui}) async {
    if (_rappelsRepondus != null || _recherche) return;
    _rappelsRepondus = oui;
    if (oui) _rappelsAccueil = true;
    _proposer(const []);
    _jeune(oui ? PocAssistantTextes.rappelsOui : PocAssistantTextes.pasMaintenant);
    await _chercher(() {
      if (!oui) {
        _ia(PocAssistantTextes.rappelsRefuses);
        return;
      }
      _ia(
        '${PocAssistantTextes.rappelsNoteTexte}\n\n${PocAssistantTextes.rappelsFrequenceTexte(_rappelsParSemaine)}',
        titre: PocAssistantTextes.rappelsNoteTitre,
        humeur: LumoHumeur.trouve,
      );
      _proposerLesReglagesDesRappels();
    }, delai: delaiSuite);
  }

  /// Sous « C'est noté ✅ » (maquette O4) : la notification, tant qu'elle n'est pas activée, et la fréquence.
  void _proposerLesReglagesDesRappels() {
    _proposer([
      if (!_rappelsNotification)
        const PocAssistantChoix(PocAssistantTextes.rappelsAussiNotification, PocAssistantGeste.rappelsNotification),
      const PocAssistantChoix(PocAssistantTextes.rappelsChangerFrequence, PocAssistantGeste.rappelsFrequence),
    ], indice: PocAssistantTextes.rappelsArreter);
  }

  /// Lumo (maquettes R2 et B1) : le message de relance d'une candidature restée sans réponse. Écrit à l'avance dans la
  /// démo ; rédigé par Albert dans l'essai (le serveur reçoit le poste, l'entreprise et le nombre de jours, rien sur
  /// le jeune). Si Albert ne répond pas, le message écrit à l'avance le remplace.
  Future<void> preparerRelance(PocAssistantContexte contexte, {String libelle = PocAssistantTextes.relanceOui}) async {
    final candidature = candidatureARelancer;
    if (candidature == null || _recherche) return;
    final generation = _generation;
    _proposer(const []);
    _jeune(libelle);
    _recherche = true;
    _attente = PocAssistantTextes.relancePreparation;
    notifyListeners();
    PocAssistantAlbertRelance? redigee;
    final client = _albert;
    if (client != null && _albertActif) {
      try {
        redigee = await client.relance(profil: contexte.profil, candidature: candidature);
      } catch (_) {
        redigee = null;
      }
    } else {
      await Future<void>.delayed(delaiReponse);
    }
    // La conversation a été effacée, ou la démo relancée, pendant l'attente.
    if (generation != _generation) return;
    _recherche = false;
    _attente = null;
    _relanceFaite = true;
    // La carte « Relancer… » de « Pour toi » n'a plus lieu d'être.
    _retirerLaSuggestion(PocAssistantTypeSuggestion.relance);
    _ia(
      PocAssistantTextes.relanceIntro,
      parAlbert: redigee != null,
      pieces: [
        PocAssistantPieceRelance(
          message:
              redigee?.message ??
              PocAssistantTextes.relanceMessage(candidature.poste, candidature.entreprise, candidature.jours),
          conseils: redigee?.conseils ?? PocAssistantTextes.relanceConseil,
        ),
      ],
    );
    notifyListeners();
    await _annoncerLesOffres(generation, contexte);
  }

  /// Lumo (maquette B1) : une fois le rappel de la candidature traité, le second rappel du jour, les nouvelles
  /// offres. Seulement dans une conversation ouverte par ce rappel : ailleurs, Lumo ne relance pas de lui-même.
  Future<void> _annoncerLesOffres(int generation, PocAssistantContexte contexte) async {
    if (generation != _generation || !_rappelDeCandidatureDuJour || _offresProposees || _offresEcartees) return;
    _offresProposees = true;
    await _chercher(() => _ajouterLesOffres(contexte), delai: delaiSuite);
  }

  void _ajouterLesOffres(PocAssistantContexte contexte) {
    _ia(
      PocAssistantTextes.rappelOffres,
      rappel: true,
      pieces: [PocAssistantPieceRecherche(_rechercheDuScenario(contexte))],
    );
    _proposer(
      const [PocAssistantChoix(PocAssistantTextes.offresPasInteresse, PocAssistantGeste.offresPasInteresse)],
      indice: PocAssistantTextes.rappelAutreQuestion,
      enPlus: _questions(contexte),
      aideHumaine: true,
    );
  }

  /// Le scénario de la démo : la recherche d'alternances de cariste, autour de la commune du jeune. Sans commune
  /// connue, la carte ne dit pas où : l'écran de recherche ne serait pas rempli.
  PocAssistantRechercheComprise _rechercheDuScenario(PocAssistantContexte contexte) {
    final commune = contexte.profil.commune ?? '';
    return PocAssistantRechercheComprise(
      type: PocAssistantTypeRecherche.offresAlternance,
      motsCles: PocAssistantTextes.rappelOffresMots,
      commune: commune,
      titre: PocAssistantTextes.rappelOffresTitre,
      description: PocAssistantTextes.rappelOffresDescription,
      rayonKm: commune.isEmpty ? null : PocAssistantTextes.rappelOffresRayonKm,
      publieeDepuisJours: PocAssistantTextes.rappelOffresPublieesDepuisJours,
    );
  }

  /// Les questions proposées sous un rappel ou sous « Pour toi » : celles de la maquette auxquelles Lumo sait
  /// répondre, puis les demandes que le plan du jeune inspire. Quatre au plus.
  List<PocAssistantChoix> _questions(PocAssistantContexte contexte, {bool alternance = false}) {
    final libelles = <String>{
      if (alternance) PocAssistantTextes.questionAlternance,
      PocAssistantTextes.questionPermis,
      // Sans Albert, la démo ne sait pas répondre à ces deux questions-là.
      if (albertActif) ...[
        if (alternance) PocAssistantTextes.questionCariste,
        PocAssistantTextes.questionJobDating,
      ],
      for (final depart in _departs(contexte))
        if (depart.libelle != PocAssistantTextes.demandePermis) depart.libelle,
    };
    return [
      for (final libelle in libelles.take(_questionsAuPlus)) PocAssistantChoix(libelle, PocAssistantGeste.demander),
    ];
  }

  /// Lumo (maquette A1) : au plus trois suggestions, tirées du scénario de la démo (les offres, la candidature) et du
  /// plan du jeune (un événement qui sert un de ses objectifs).
  List<PocAssistantSuggestion> _suggestions(PocAssistantContexte contexte) {
    final candidature = candidatureARelancer;
    final commune = contexte.profil.commune ?? '';
    final evenement = _donnees.evenement;
    final permis = contexte.objectifDuTheme('PAS_DE_PERMIS');
    return [
      if (!_offresEcartees)
        PocAssistantSuggestion(
          type: PocAssistantTypeSuggestion.offres,
          surtitre: PocAssistantTextes.pourToiOffresSurtitre,
          titre: PocAssistantTextes.pourToiOffresTitre,
          texte: PocAssistantTextes.pourToiOffresTexte(commune),
          action: PocAssistantTextes.voirLesOffres,
          pourquoi: PocAssistantTextes.pourToiOffresPourquoi(commune),
          recherche: _rechercheDuScenario(contexte),
        ),
      if (candidature != null)
        PocAssistantSuggestion(
          type: PocAssistantTypeSuggestion.relance,
          surtitre: PocAssistantTextes.pourToiRelanceSurtitre,
          titre: PocAssistantTextes.pourToiRelanceTitre(candidature.entreprise),
          texte: PocAssistantTextes.pourToiRelanceTexte(candidature.poste, candidature.jours),
          action: PocAssistantTextes.pourToiRelanceAction,
          pourquoi: PocAssistantTextes.pourToiRelancePourquoi(candidature.entreprise, candidature.jours),
        ),
      if (evenement != null && permis != null && !permis.isComplete && !_evenementEcarte)
        PocAssistantSuggestion(
          type: PocAssistantTypeSuggestion.evenement,
          surtitre: PocAssistantTextes.pourToiEvenementSurtitre,
          titre: evenement.titre,
          texte: PocAssistantTextes.pourToiEvenementTexte(
            pocAssistantCreneau(evenement),
            aDistance: evenement.aDistance,
            organisateur: evenement.organisateur,
          ),
          action: PocAssistantTextes.voirEvenement,
          pourquoi: PocAssistantTextes.pourToiEvenementPourquoi(
            PocAssistantTextes.nomCourt(permis.theme, permis.title),
          ),
          cible: evenement.id,
        ),
    ].where((suggestion) => !_suggestionsEcartees.contains(suggestion.type)).toList();
  }

  /// Lumo (maquette A1) : « Plus tard » sur une carte « Pour toi » la retire du carrousel, jusqu'au lendemain.
  void ecarterSuggestion(PocAssistantSuggestion suggestion) {
    _suggestionsEcartees.add(suggestion.type);
    _retirerLaSuggestion(suggestion.type);
    notifyListeners();
  }

  void _retirerLaSuggestion(PocAssistantTypeSuggestion type) {
    final index = _fil.indexWhere((element) => element is PocAssistantPourToi);
    if (index < 0) return;
    final bloc = _fil[index] as PocAssistantPourToi;
    final restantes = [
      for (final autre in bloc.suggestions)
        if (autre.type != type) autre,
    ];
    if (restantes.length == bloc.suggestions.length) return;
    if (restantes.isEmpty) {
      _fil.removeAt(index);
    } else {
      // Même identifiant : le bloc garde sa place et son défilement à l'écran.
      _fil[index] = PocAssistantPourToi(bloc.id, suggestions: restantes);
    }
  }

  /// Lumo (maquette A1) : « Pourquoi cette suggestion ? ».
  void expliquerSuggestion(PocAssistantSuggestion suggestion) {
    if (_recherche) return;
    _ia(suggestion.pourquoi);
    notifyListeners();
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
        _evenementEcarte = true;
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
      case PocAssistantGeste.rappelsNotification:
        _rappelsNotification = true;
        return _repondreAuChoix(
          choix,
          PocAssistantTextes.rappelsNotificationActivee,
          puis: _proposerLesReglagesDesRappels,
        );
      case PocAssistantGeste.rappelsFrequence:
        // La page ouvre les réglages de Lumo, où la fréquence se choisit.
        return;
      case PocAssistantGeste.preparerRelance:
        return preparerRelance(contexte, libelle: choix.libelle);
      case PocAssistantGeste.relancePlusTard:
        final generation = _generation;
        _candidatureReporteeAu = _jour + _joursAvantDeReparlerDeLaCandidature;
        await _repondreAuChoix(choix, PocAssistantTextes.relancePlusTardReponse);
        return _annoncerLesOffres(generation, contexte);
      case PocAssistantGeste.pourquoiRappel:
        final candidature = candidatureARelancer;
        if (candidature == null) return;
        return _repondreAuChoix(
          choix,
          PocAssistantTextes.reponsePourquoiRappel(candidature.entreprise, candidature.jours),
          puis: () => _proposerLaRelance(avecPourquoi: false),
        );
      case PocAssistantGeste.offresPasInteresse:
        _offresEcartees = true;
        return _repondreAuChoix(
          choix,
          PocAssistantTextes.reponseOffresPasInteresse,
          puis: () => _proposer(_questions(contexte), aideHumaine: true),
        );
    }
  }

  /// Sous le rappel d'une candidature (maquette R2).
  void _proposerLaRelance({bool avecPourquoi = true}) {
    _proposer([
      const PocAssistantChoix(PocAssistantTextes.relanceOui, PocAssistantGeste.preparerRelance),
      const PocAssistantChoix(PocAssistantTextes.plusTard, PocAssistantGeste.relancePlusTard),
      if (avecPourquoi) const PocAssistantChoix(PocAssistantTextes.pourquoiRappel, PocAssistantGeste.pourquoiRappel),
    ], indice: PocAssistantTextes.indiceAutreQuestion);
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
        // Le bilan vient des réponses du jeune, pas du référentiel : les cartes sont des pistes pour la suite, pas
        // des sources.
        sources: const [],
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
      // L'avis vient de la photo du CV, pas du référentiel : les cartes sont des pistes pour la suite, pas des
      // sources.
      sources: const [],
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
    notifyListeners();
  }

  void objectifAjoute(PocAssistantObjectifPropose objectif) {
    _objectifsRepondus[objectif.id] = true;
    _objectifsNouveaux.add(objectif.id);
    _ligne(PocAssistantTextes.objectifAjoute);
    _ia(PocAssistantTextes.reponseObjectifAjoute);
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

  /// Les rappels dans l'app. Coupés, le rappel qui attendait sur l'accueil s'en va avec sa pastille.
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

  /// Lumo (maquette O4, « Changer la fréquence ») : un ou deux jours avec un rappel par semaine.
  void reglerRappelsParSemaine(int parSemaine) {
    _rappelsParSemaine = parSemaine.clamp(1, pocAssistantRappelsParSemaineAuPlus);
    notifyListeners();
  }

  void simulerPanne(bool active) {
    _panneSimulee = active;
    notifyListeners();
  }

  /// « Nouvelle conversation » : les messages s'effacent. Le plan d'action, l'agenda, les réglages et les rappels à
  /// venir ne changent pas.
  void effacer() {
    _generation++;
    _effacerLesMessages();
    notifyListeners();
  }

  void notificationVue() {
    if (_notification == null) return;
    _notification = null;
    notifyListeners();
  }

  /// Démo : un jour passe. La conversation de la veille s'efface (« Rien n'est gardé »), puis Lumo prépare son
  /// rappel du jour s'il en a un. Rend faux quand aucun rappel n'attend le jeune ; [dernierLendemain] dit pourquoi.
  bool passerAuLendemain(PocAssistantContexte contexte) {
    _jour++;
    _generation++;
    _effacerLesMessages();
    _suggestionsEcartees.clear();
    var relance = _relance;
    if (relance == null) {
      relance = _prochaineRelance(contexte);
      if (relance != null) _joursDeRappel.add(_jour);
    }
    _relance = relance;
    if (relance == null) {
      _dernierLendemain = _raisonDuSilence();
      notifyListeners();
      return false;
    }
    _dernierLendemain = PocAssistantLendemain.rappel;
    final annonce = _annonce(relance, contexte);
    if (_rappelsAccueil) {
      _motAccueil = annonce.mot;
      _pastilleAccueil = true;
    }
    if (_rappelsNotification) _notification = annonce.notification;
    notifyListeners();
    return true;
  }

  bool get _rappelsActives => _rappelsAccueil || _rappelsNotification;

  /// Nombre de jours avec un rappel sur les sept derniers jours de la démo, aujourd'hui compris.
  int get _rappelsDeLaSemaine => _joursDeRappel.where((jour) => _jour - jour < _joursDUneSemaine).length;

  PocAssistantLendemain _raisonDuSilence() {
    if (!_rappelsActives) return PocAssistantLendemain.rappelsCoupes;
    if (_rappelsDeLaSemaine >= _rappelsParSemaine) return PocAssistantLendemain.limiteAtteinte;
    return PocAssistantLendemain.rien;
  }

  /// Les messages s'effacent : à la demande du jeune, ou parce que le jour a changé. Ce que Lumo regarde pour ses
  /// rappels (l'action suivie, ce qu'il a déjà proposé) n'est pas un message : il le garde.
  void _effacerLesMessages() {
    if (_fil.isNotEmpty) _dejaVenu = true;
    _fil.clear();
    _avis.clear();
    _proposer(const []);
    _recherche = false;
    _attente = null;
    _actionOuverte = null;
    _toursAlbert.clear();
    _entretien = null;
    _dateDuFil = null;
    _rappelDeCandidatureDuJour = false;
  }

  /// Retour à la démo d'origine : plus aucun rappel prévu, plus rien de retenu.
  void _oublierLesRappels() {
    _motAccueil = null;
    _pastilleAccueil = false;
    _notification = null;
    _relance = null;
    _actionSuivie = null;
    _actionRegardee = null;
    _rappelDemande = false;
    _reprisesFaites.clear();
    _objectifsEcartes.clear();
    _objectifsProposes.clear();
    _evenementPropose = false;
    _evenementEcarte = false;
    _rappelsProposes = false;
    _rappelsRepondus = null;
    _relanceFaite = false;
    _candidatureRappelee = false;
    _candidatureReporteeAu = null;
    _offresProposees = false;
    _offresEcartees = false;
    _suggestionsEcartees.clear();
    _joursDeRappel.clear();
    _dernierLendemain = PocAssistantLendemain.rien;
  }

  int _id() => _prochainId++;

  /// Tout ce qui entre dans le fil se range sous « Aujourd'hui » : le premier message du jour pose le séparateur.
  void _ajouter(PocAssistantElement element) {
    _marquerLeJour();
    _fil.add(element);
  }

  void _marquerLeJour() {
    _dateDuFil ??= clock.now();
    final dernier = _fil.whereType<PocAssistantJour>().lastOrNull;
    if (dernier == null || dernier.jour != _jour) _fil.add(PocAssistantJour(_id(), jour: _jour));
  }

  /// Rend l'identifiant du message, pour le marquer « non envoyé » si le serveur de l'essai ne répond pas.
  int _jeune(String texte) {
    final id = _id();
    _ajouter(PocAssistantMessageJeune(id, texte: texte, date: clock.now()));
    return id;
  }

  /// Un message de Lumo. Sans [sources] données, ce sont les services et les écrans de l'app que montrent ses
  /// cartes ; un rappel n'en affiche pas. Sans [humeur] donnée, Lumo « a trouvé » dès qu'il montre un résultat.
  void _ia(
    String texte, {
    List<PocAssistantPiece> pieces = const [],
    bool parAlbert = false,
    String? titre,
    LumoHumeur? humeur,
    bool rappel = false,
    List<String> points = const [],
    List<String>? sources,
  }) {
    _ajouter(
      PocAssistantMessageIa(
        _id(),
        texte: texte,
        date: clock.now(),
        pieces: pieces,
        parAlbert: parAlbert,
        titre: titre,
        humeur: humeur ?? (!rappel && pieces.any(_estUnResultat) ? LumoHumeur.trouve : null),
        rappel: rappel,
        points: points,
        sources: sources ?? (rappel ? const [] : _sourcesDe(pieces)),
      ),
    );
  }

  static bool _estUnResultat(PocAssistantPiece piece) => switch (piece) {
    PocAssistantPieceService() ||
    PocAssistantPieceOffres() ||
    PocAssistantPieceEvenement() ||
    PocAssistantPieceRecherche() ||
    PocAssistantPieceTestMetiers() ||
    PocAssistantPieceAvisCv() ||
    PocAssistantPieceBilanEntretien() ||
    PocAssistantPieceRelance() => true,
    PocAssistantPieceProgression() ||
    PocAssistantPieceObjectif() ||
    PocAssistantPieceQuestion() ||
    PocAssistantPieceRappels() => false,
  };

  /// Ce que Lumo a regardé pour répondre : le service de chaque carte (ou l'action, sans service nommé), la
  /// recherche ou les événements de l'app, le plan du jeune. Une fois chacun, jamais rien d'inventé.
  static List<String> _sourcesDe(List<PocAssistantPiece> pieces) {
    final sources = <String>{};
    for (final piece in pieces) {
      switch (piece) {
        case PocAssistantPieceService(:final service):
          sources.add(service.nomService ?? service.libelle);
        case PocAssistantPieceOffres() || PocAssistantPieceRecherche():
          sources.add(PocAssistantTextes.sourceRecherche);
        case PocAssistantPieceEvenement():
          sources.add(PocAssistantTextes.sourceEvenements);
        case PocAssistantPieceProgression():
          sources.add(PocAssistantTextes.sourcePlan);
        case PocAssistantPieceObjectif() ||
            PocAssistantPieceTestMetiers() ||
            PocAssistantPieceAvisCv() ||
            PocAssistantPieceQuestion() ||
            PocAssistantPieceBilanEntretien() ||
            PocAssistantPieceRappels() ||
            PocAssistantPieceRelance():
          break;
      }
    }
    return sources.toList();
  }

  void _ligne(String texte, {bool information = false}) {
    _ajouter(PocAssistantLigneSysteme(_id(), texte: texte, information: information));
  }

  /// Les réponses rapides sous le fil. Une liste vide retire tout : titre, phrase d'aide, tags en plus.
  void _proposer(
    List<PocAssistantChoix> choix, {
    String? titre,
    PocAssistantPresentationChoix presentation = PocAssistantPresentationChoix.tags,
    List<PocAssistantChoix> enPlus = const [],
    String? indice,
    bool aideHumaine = false,
  }) {
    final vide = choix.isEmpty && enPlus.isEmpty;
    _choix = choix;
    _choixEnPlus = enPlus;
    _titreChoix = vide ? null : titre;
    _presentationChoix = vide ? PocAssistantPresentationChoix.tags : presentation;
    _indiceChoix = vide ? null : indice;
    _aideHumaine = !vide && aideHumaine;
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

  /// Le bonjour de la première fois (maquette O2) : Lumo dit où il cherche, puis propose par quoi commencer, une
  /// « option de question » par objectif du plan.
  void _saluer(PocAssistantContexte contexte) {
    _ia(
      PocAssistantTextes.salutTexte,
      titre: PocAssistantTextes.salutTitre(contexte.prenom),
      humeur: LumoHumeur.bonjour,
    );
    if (albertActif) _ligne(PocAssistantTextes.albertActive, information: true);
    final departs = _departs(contexte);
    _proposer(
      // Quatre lignes au plus, dont le point sur le plan, toujours en dernier.
      departs.length <= _questionsAuPlus ? departs : [...departs.take(_questionsAuPlus - 1), departs.last],
      titre: PocAssistantTextes.parQuoiCommencer,
      presentation: PocAssistantPresentationChoix.options,
      // Essai « Albert » : l'avis sur un CV et l'entraînement à un entretien se proposent dès le bonjour.
      enPlus: albertActif ? _choixCvEntretien : const [],
      indice: PocAssistantTextes.indiceEcrire,
    );
  }

  /// Le jeune revient, fil vide (maquette A1) : ce que Lumo a « pour lui », puis de quoi poser une question. Sans
  /// rien à lui proposer, Lumo redit simplement bonjour.
  void _accueillir(PocAssistantContexte contexte) {
    final suggestions = _suggestions(contexte);
    if (suggestions.isEmpty) {
      _saluer(contexte);
      return;
    }
    // Pas de séparateur « Aujourd'hui » au-dessus de « Pour toi » : il arrive avec le premier message.
    _dateDuFil ??= clock.now();
    _fil.add(PocAssistantPourToi(_id(), suggestions: suggestions));
    _proposer(
      _questions(contexte, alternance: true),
      presentation: PocAssistantPresentationChoix.poseTaQuestion,
      // Essai « Albert » : comme au bonjour, l'avis sur un CV et l'entraînement à un entretien restent proposés.
      enPlus: albertActif ? _choixCvEntretien : const [],
    );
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
      points: reponse.points,
      // Les sources viennent du serveur : les lignes du référentiel qu'Albert a reçues pour répondre, et la recherche
      // de l'app quand il en a préparé une. L'app n'en ajoute aucune.
      sources: reponse.sources,
      pieces: [
        if (recherche != null) ...[
          for (final evenement in _evenementsPour(recherche, demande)) PocAssistantPieceEvenement(evenement),
          PocAssistantPieceRecherche(recherche),
        ],
        for (final service in _servicesDe(reponse.cartes, contexte)) PocAssistantPieceService(service),
      ],
    );
    // « Pour aller plus loin » : les questions qu'Albert propose. Les choix propres à une catégorie les remplacent.
    _proposerLesSuites(reponse.suites, memeSansCarte: true);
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

  /// Premières demandes proposées : une par objectif du plan (quatre au plus), puis le point sur le plan. Chacune
  /// porte l'emoji de son objectif dans le plan, pour la pastille des « options de question » (maquette O2).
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
        if (themes.contains(entree.key)) entree,
    ];
    return [
      for (final demande in demandes.take(4))
        PocAssistantChoix(demande.value, PocAssistantGeste.demander, emoji: actionPlanEmojiForTheme(demande.key)),
      if (themes.isNotEmpty)
        const PocAssistantChoix(PocAssistantTextes.demandeBilan, PocAssistantGeste.demander, emoji: '📋'),
      if (themes.isEmpty) ...const [
        PocAssistantChoix(PocAssistantTextes.vagueMetier, PocAssistantGeste.demander, emoji: '🧭'),
        PocAssistantChoix(PocAssistantTextes.vagueFormer, PocAssistantGeste.demander, emoji: '📚'),
        PocAssistantChoix(PocAssistantTextes.vagueArgent, PocAssistantGeste.demander, emoji: '💶'),
      ],
    ];
  }

  void _repondre(PocAssistantIntention intention, PocAssistantContexte contexte, {required String demande}) {
    switch (intention) {
      case PocAssistantIntention.alternance:
        _repondreAlternance(contexte, demande);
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

  /// Lumo (maquette A3), démo sans Albert : une demande d'alternance reçoit une recherche préparée, que le jeune
  /// ouvre dans l'app. La logistique n'est retenue que s'il en parle ; la commune est celle de son questionnaire.
  void _repondreAlternance(PocAssistantContexte contexte, String demande) {
    final dite = _normaliser(demande);
    final cariste = dite.contains(' cariste');
    final logistique = cariste || dite.contains(' logisti') || dite.contains(' entrepot');
    final commune = contexte.profil.commune ?? '';
    _ia(
      PocAssistantTextes.alternanceReponse(logistique: logistique, presDeChezToi: commune.isNotEmpty),
      points: const [PocAssistantTextes.pointAlternance, PocAssistantTextes.pointAlerte],
      pieces: [
        PocAssistantPieceRecherche(
          PocAssistantRechercheComprise(
            type: PocAssistantTypeRecherche.offresAlternance,
            motsCles: cariste
                ? PocAssistantTextes.rappelOffresMots
                : logistique
                ? PocAssistantTextes.alternanceLogistiqueMots
                : '',
            commune: commune,
            titre: cariste
                ? PocAssistantTextes.rappelOffresTitre
                : logistique
                ? PocAssistantTextes.alternanceLogistiqueTitre
                : null,
          ),
        ),
      ],
    );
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

  /// Le rappel du jour, s'il y en a un. Un rappel que le jeune a demandé (« Oui, demain ») passe toujours. Les
  /// autres attendent qu'il ait activé les rappels, et que Lumo n'ait pas déjà écrit autant de jours qu'il l'accepte
  /// cette semaine. Dans l'ordre : la candidature sans réponse et les nouvelles offres (le scénario de la démo), puis
  /// l'action commencée, un objectif pas commencé, un événement.
  _Relance? _prochaineRelance(PocAssistantContexte contexte) {
    final suivie = _actionSuivie == null ? null : contexte.action(_actionSuivie!);
    final aReprendre = suivie != null && !suivie.done && !_reprisesFaites.contains(suivie.id);
    if (aReprendre && _rappelDemande) return _Relance(_TypeRelance.reprise, cible: suivie.id, rappel: true);
    if (!_rappelsActives || _rappelsDeLaSemaine >= _rappelsParSemaine) return null;
    final reportee = _candidatureReporteeAu;
    if (!_relanceFaite && (!_candidatureRappelee || (reportee != null && _jour >= reportee))) {
      return const _Relance(_TypeRelance.candidature);
    }
    if (!_offresProposees && !_offresEcartees) return const _Relance(_TypeRelance.offres);
    if (aReprendre) return _Relance(_TypeRelance.reprise, cible: suivie.id);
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
      _TypeRelance.candidature || _TypeRelance.offres => null,
    };
    final nomCourt = PocAssistantTextes.nomCourt(objectif?.theme ?? '', objectif?.title ?? '');
    switch (relance.type) {
      case _TypeRelance.candidature:
        final candidature = candidatureARelancer ?? pocAssistantCandidatureDeDemo;
        return (
          mot: PocAssistantTextes.tuileCandidature(candidature.entreprise, candidature.jours),
          notification: PocAssistantNotification(
            titre: PocAssistantTextes.notificationCandidatureTitre(candidature.entreprise),
            corps: PocAssistantTextes.notificationCandidatureCorps(candidature.jours),
          ),
        );
      case _TypeRelance.offres:
        return (
          mot: PocAssistantTextes.tuileOffres,
          notification: const PocAssistantNotification(
            titre: PocAssistantTextes.notificationOffresTitre,
            corps: PocAssistantTextes.notificationOffresCorps,
          ),
        );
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

  /// Le rappel du jour s'écrit dans le fil, signé « Lumo · 9 h 02 · Rappel » (maquette R2).
  void _ajouterRelance(_Relance relance, PocAssistantContexte contexte) {
    switch (relance.type) {
      case _TypeRelance.candidature:
        final candidature = candidatureARelancer;
        if (candidature == null) return;
        _nouveauJour();
        _candidatureRappelee = true;
        _candidatureReporteeAu = null;
        _rappelDeCandidatureDuJour = true;
        _ia(
          PocAssistantTextes.rappelCandidature(contexte.prenom, candidature.entreprise, candidature.jours),
          rappel: true,
        );
        _proposerLaRelance();
      case _TypeRelance.offres:
        if (_offresEcartees) return;
        _nouveauJour();
        _offresProposees = true;
        _ajouterLesOffres(contexte);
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
          rappel: true,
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
          rappel: true,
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
          rappel: true,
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
