import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';

// POC « assistant IA », mode démo. Il n'y a pas d'IA derrière : ce fichier reconnaît quelques demandes à leurs mots
// et répond avec des phrases écrites à l'avance et les vraies actions du plan du jeune. Le fil, les réglages et les
// rappels vivent en mémoire jusqu'à la prochaine entrée en démo. Rien ne part sur le réseau.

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
      notifyListeners();
      return;
    }
    _jeune(demande);
    final intention = pocAssistantIntention(demande);
    // Le message de sécurité est fixe et s'affiche tout de suite : l'assistant ne « cherche » pas.
    if (intention == PocAssistantIntention.detresse) {
      _ajouter(PocAssistantMessageSecurite(_id(), date: clock.now()));
      notifyListeners();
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

  /// Après une panne : le message resté « non envoyé » repart.
  Future<void> reessayer(PocAssistantPanne panne, PocAssistantContexte contexte) async {
    final index = _fil.indexOf(panne);
    if (index < 0) return;
    _fil.removeAt(index);
    if (index > 0) {
      final precedent = _fil[index - 1];
      if (precedent is PocAssistantMessageJeune && precedent.nonEnvoye) _fil.removeAt(index - 1);
    }
    await demander(panne.demande, contexte);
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
    }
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

  void _jeune(String texte) => _ajouter(PocAssistantMessageJeune(_id(), texte: texte, date: clock.now()));

  void _ia(String texte, {List<PocAssistantPiece> pieces = const []}) {
    _ajouter(PocAssistantMessageIa(_id(), texte: texte, date: clock.now(), pieces: pieces));
  }

  void _ligne(String texte) => _ajouter(PocAssistantLigneSysteme(_id(), texte: texte));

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
    _proposer(_departs(contexte), titre: PocAssistantTextes.ideesPlan);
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
