import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_criteres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/emploi/emploi_filtres_recherche.dart';
import 'package:pass_emploi_app/features/recherche/recherche_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/models/offre_emploi.dart';
import 'package:pass_emploi_app/pages/evenement_emploi/evenement_emploi_details_page.dart';
import 'package:pass_emploi_app/pages/offre_emploi/offre_emploi_details_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_emploi_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_immersion_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_service_civique_page.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_demarrage.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_fil.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_recherche.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_cartes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fenetres.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fil.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_photo.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_reglages_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_saisie.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/chercher_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';
import 'package:pass_emploi_app/utils/launcher_utils.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/action_plan_declaration_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/bottom_sheets.dart';
import 'package:pass_emploi_app/widgets/bottom_sheets/offre_emploi_alerte_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';
import 'package:redux/redux.dart';

// POC « assistant IA » : le contenu de l'onglet « Lumo » (voir lumo_page.dart), d'après les maquettes du 11/12/2026.
// La présentation à la première ouverture, puis la conversation. Ce fichier relie le fil à l'app : ouvrir un site, un
// écran ou une recherche déjà remplie, demander « Tu as pu le faire ? », déclarer une action, en ajouter ou en retirer
// une du plan, créer une alerte, copier un message de relance.

/// Espace entre deux messages du fil, et entre les blocs d'un même message (maquette : 20 et 12).
const _entreMessages = 20.0;
const _entreBlocs = DsfrSpacings.s3v;

class PocAssistantOnglet extends StatefulWidget {
  const PocAssistantOnglet({super.key});

  @override
  State<PocAssistantOnglet> createState() => _PocAssistantOngletState();
}

class _PocAssistantOngletState extends State<PocAssistantOnglet> {
  @override
  void initState() {
    super.initState();
    if (!PocAssistant.instance.introVue) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _presenterLumo());
    }
  }

  /// La première fois, Lumo se présente dans une fenêtre du bas (maquette O1). « C'est parti », un geste vers le bas
  /// ou un toucher à côté : dans tous les cas la présentation a été vue, elle ne revient pas.
  Future<void> _presenterLumo() async {
    final assistant = PocAssistant.instance;
    if (!mounted || assistant.introVue) return;
    await PocLumoDemarrage.show(context);
    assistant.accepterIntro();
  }

  @override
  Widget build(BuildContext context) => const PocAssistantConversation();
}

class PocAssistantConversation extends StatefulWidget {
  const PocAssistantConversation({super.key});

  /// Ouvre un site ou lance un appel hors de l'application. Les tests le remplacent.
  static Future<bool> Function(String url) ouvrirLien = launchExternalUrl;

  /// « 14 h 02 », comme dans la signature des messages de Lumo.
  static String heure(DateTime date) => '${date.hour} h ${date.minute.toString().padLeft(2, '0')}';

  @override
  State<PocAssistantConversation> createState() => _PocAssistantConversationState();
}

class _PocAssistantConversationState extends State<PocAssistantConversation> with WidgetsBindingObserver {
  final PocAssistant _assistant = PocAssistant.instance;
  final TextEditingController _saisie = TextEditingController();
  final FocusNode _focusSaisie = FocusNode();
  final ScrollController _defilement = ScrollController();

  // Une clé par élément du fil : un nouveau message se montre depuis son début, pas depuis sa fin.
  final Map<int, GlobalKey> _cles = {};

  int _nombreElements = 0;
  bool _recherche = false;
  bool _questionOuverte = false;
  bool _sortiDeLApp = false;
  bool _routeCourante = true;

  // Actions que le jeune vient d'ajouter à son plan : leur carte le montre sans attendre que le plan soit relu.
  final Set<String> _ajoutsEnAttente = {};

  // Essai « Albert » : le choix d'une photo du CV.
  late final PocAssistantPhoto _photo = PocAssistantPhoto.fabrique();
  bool _choixDePhotoOuvert = false;

  Store<AppState> get _store => StoreProvider.of<AppState>(context, listen: false);

  PocAssistantContexte _contexte() => PocAssistantContexte.depuis(_store.state);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _nombreElements = _assistant.fil.length;
    _recherche = _assistant.recherche;
    _assistant.addListener(_surChangement);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ouvrir());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Au retour d'un écran ouvert par-dessus (les réglages, par exemple) : un fil vidé entre-temps se rouvre.
    final courante = ModalRoute.of(context)?.isCurrent ?? true;
    if (courante && !_routeCourante) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _rouvrirSiVide());
    }
    _routeCourante = courante;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _assistant.removeListener(_surChangement);
    _saisie.dispose();
    _focusSaisie.dispose();
    _defilement.dispose();
    super.dispose();
  }

  // Au retour d'un site ouvert depuis une carte, l'assistant demande si l'action a pu être faite.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _sortiDeLApp = true;
    } else if (state == AppLifecycleState.resumed && _sortiDeLApp) {
      _sortiDeLApp = false;
      _demanderSiFait();
    }
  }

  Future<void> _ouvrir() async {
    await _assistant.preparer();
    if (!mounted) return;
    _assistant.ouvrir(_contexte());
    await _demanderSiFait();
  }

  /// Le fil vient d'être vidé (« Nouvelle conversation », « Effacer », un jour qui passe dans la démo) : Lumo
  /// accueille de nouveau le jeune. Tant qu'un autre écran est ouvert par-dessus, rien ne s'écrit : le rappel du
  /// lendemain attend que le jeune revienne le lire.
  Future<void> _rouvrirSiVide() async {
    if (!mounted || _assistant.fil.isNotEmpty) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    await _assistant.preparer();
    if (!mounted || _assistant.fil.isNotEmpty) return;
    _assistant.ouvrir(_contexte());
  }

  void _surChangement() {
    final avant = _nombreElements;
    final nombre = _assistant.fil.length;
    final recherche = _assistant.recherche;
    final nouveau = nombre != avant || recherche != _recherche;
    final rechercheCommence = recherche && !_recherche;
    _nombreElements = nombre;
    _recherche = recherche;
    // Un avis donné sur une réponse plus haut ne fait pas défiler.
    if (!nouveau || !mounted) return;
    if (nombre == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _rouvrirSiVide());
      return;
    }
    final fil = _assistant.fil;
    // Ce qu'il faut montrer : « Lumo cherche… », tout en bas ; sinon le début de ce qui vient d'arriver, avec la
    // question du jeune juste au-dessus quand c'est une réponse.
    int? premier;
    if (!rechercheCommence && nombre != avant) {
      premier = nombre > avant ? avant : 0;
      if (premier > 0 && _estDuJeune(fil[premier - 1])) premier--;
    }
    final cible = premier == null ? null : fil[premier].id;
    WidgetsBinding.instance.addPostFrameCallback((_) => _montrer(cible));
  }

  static bool _estDuJeune(PocAssistantElement element) {
    return element is PocAssistantMessageJeune || element is PocAssistantPhotoJeune;
  }

  /// Fait défiler jusqu'au début de l'élément [id] ; sans élément, jusqu'en bas du fil.
  void _montrer(int? id) {
    if (!mounted || !_defilement.hasClients) return;
    final sansAnimation = MediaQuery.disableAnimationsOf(context);
    const duree = Duration(milliseconds: 250);
    final cible = id == null ? null : _cles[id]?.currentContext;
    if (cible == null) {
      if (_defilement.offset <= 0) return;
      if (sansAnimation) {
        _defilement.jumpTo(0);
      } else {
        _defilement.animateTo(0, duration: duree, curve: Curves.easeOut);
      }
      return;
    }
    // Le fil part du bas : « 1 » aligne le haut de l'élément sur le haut de l'écran, sans dépasser la fin du fil.
    Scrollable.ensureVisible(
      cible,
      alignment: 1,
      duration: sansAnimation ? Duration.zero : duree,
      curve: Curves.easeOut,
    );
  }

  void _rafraichirLePlan() => _store.dispatch(OnboardingQuestionnaireRequestAction());

  Future<void> _lancer(String url) async {
    try {
      await PocAssistantConversation.ouvrirLien(url);
    } catch (_) {
      // Sans navigateur ni téléphone, rien ne s'ouvre : la conversation continue.
    }
  }

  Future<void> _ouvrirService(PocAssistantService service) async {
    final action = _contexte().action(service.id);
    final aSuivre = action != null && !action.done;
    final ecran = service.ecran;
    if (ecran != null) {
      if (aSuivre) _assistant.lienOuvert(service.id);
      final revenu = await _ouvrirEcran(ecran);
      if (revenu && mounted) await _demanderSiFait();
      return;
    }
    final url = service.url;
    if (url == null || url.isEmpty) return;
    if (aSuivre) _assistant.lienOuvert(service.id);
    // POC Aides Jeunes : le simulateur s'ouvre dans l'app. « Tu as pu le faire ? » part de sa fermeture, et non du
    // retour dans l'app (un lien « Faire la demande » ouvert depuis le simulateur fait sortir de l'app, puis y revenir).
    if (pocEstLeSimulateurAidesJeunes(url)) {
      await PocAidesJeunes.ouvrirSimulateur(context);
      if (mounted) await _demanderSiFait();
      return;
    }
    var ouvert = false;
    try {
      ouvert = await PocAssistantConversation.ouvrirLien(url);
    } catch (_) {
      ouvert = false;
    }
    // Le site ne s'est pas ouvert : il n'y a pas de retour à attendre.
    if (!ouvert && aSuivre) _assistant.questionRefermee();
  }

  /// Rend vrai quand le jeune est revenu de l'écran. Les événements s'ouvrent dans l'onglet « Solutions », qui
  /// remplace la conversation : la question « Tu as pu le faire ? » sera posée à sa prochaine ouverture.
  Future<bool> _ouvrirEcran(ActionPlanScreen ecran) async {
    final route = switch (ecran) {
      ActionPlanScreen.evenements => null,
      ActionPlanScreen.offresEmploi => RechercheOffreEmploiPage.materialPageRoute(onlyAlternance: false),
      ActionPlanScreen.offresAlternance => RechercheOffreEmploiPage.materialPageRoute(onlyAlternance: true),
      ActionPlanScreen.offresServiceCivique => RechercheOffreServiceCiviquePage.materialPageRoute(),
      ActionPlanScreen.offresImmersions => RechercheOffreImmersionPage.materialPageRoute(),
    };
    if (route == null) {
      _store.dispatch(HandleDeepLinkAction(EventListDeepLink(), DeepLinkOrigin.inAppNavigation));
      return false;
    }
    await Navigator.of(context).push(route);
    return true;
  }

  Future<void> _demanderSiFait() async {
    final actionId = _assistant.actionOuverte;
    if (actionId == null || _questionOuverte || !mounted) return;
    // Un autre écran est ouvert par-dessus la conversation : la question attend le retour.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final action = _contexte().action(actionId);
    if (action == null || action.done) {
      _assistant.questionRefermee();
      return;
    }
    _questionOuverte = true;
    final reponse = await PocAssistantFenetreFait.show(context, action);
    _questionOuverte = false;
    switch (reponse) {
      case null:
        _assistant.questionRefermee();
      case PocAssistantReponseFait.oui:
        await _declarer(actionId);
      case PocAssistantReponseFait.pasEncore:
        await _assistant.pasEncore(actionId);
      case PocAssistantReponseFait.pasPourMoi:
        if (!mounted) return;
        _store.dispatch(ActionPlanDeleteAction(actionId));
        await _assistant.pasPourMoi(actionId);
    }
  }

  /// La fenêtre de déclaration de l'app, « Aujourd'hui » déjà choisi. Rien n'est enregistré sans la confirmation du
  /// jeune ; s'il referme la fenêtre, la conversation reprend où elle en était.
  Future<void> _declarer(String actionId) async {
    if (!mounted) return;
    // Le magasin est pris avant la fenêtre : « Voir mon agenda » change d'onglet et retire la conversation.
    final store = _store;
    final action = PocAssistantContexte.depuis(store.state).action(actionId);
    if (action == null) {
      _assistant.questionRefermee();
      return;
    }
    if (!action.done) {
      await ActionPlanDeclarationBottomSheet.show(
        context,
        actionId,
        aujourdhuiPreselectionne: true,
        libelleRetour: PocAssistantTextes.retourConversation,
      );
    }
    final contexte = PocAssistantContexte.depuis(store.state);
    if (contexte.action(actionId)?.done == true) {
      _assistant.actionDeclaree(actionId, contexte);
    } else {
      _assistant.questionRefermee();
    }
  }

  Future<void> _choisir(PocAssistantChoix choix) async {
    final contexte = _contexte();
    final cible = choix.cible;
    switch (choix.geste) {
      case PocAssistantGeste.ecrireConseiller:
        _ecrireAuConseiller();
      case PocAssistantGeste.dejaFait:
        await _assistant.choisir(choix, contexte);
        if (cible != null) await _declarer(cible);
      case PocAssistantGeste.evenementOui:
        await _assistant.choisir(choix, contexte);
        if (cible != null && mounted) await _ouvrirEvenement(cible);
      case PocAssistantGeste.metierEnTete:
        await _assistant.choisir(choix, contexte);
        if (mounted) await Navigator.of(context).push(ChercherMetierPage.route());
      case PocAssistantGeste.avisCv:
        await _joindreCv();
      case PocAssistantGeste.rappelsFrequence:
        // « Changer la fréquence » (maquette O4) : le choix se fait dans les réglages de Lumo.
        await Navigator.of(context).push(PocAssistantReglagesPage.route());
      default:
        await _assistant.choisir(choix, contexte);
    }
  }

  /// Essai « Albert » : le jeune lit où part sa photo, puis la choisit parmi les photos du téléphone. Rien ne part
  /// avant qu'il en ait choisi une.
  Future<void> _joindreCv() async {
    if (_choixDePhotoOuvert || !_assistant.albertActif || _assistant.recherche || _assistant.entretienEnCours) return;
    _choixDePhotoOuvert = true;
    try {
      _focusSaisie.unfocus();
      final accord = await PocAssistantFenetreCv.show(context);
      if (!accord || !mounted) return;
      Uint8List? image;
      try {
        image = await _photo.choisir();
      } catch (_) {
        // Accès aux photos refusé, ou pas de photos sur cet appareil : l'assistant le dit dans la conversation.
        _assistant.photosIndisponibles();
        return;
      }
      if (image == null || !mounted) return;
      await _assistant.envoyerCv(image, _contexte());
    } finally {
      _choixDePhotoOuvert = false;
    }
  }

  /// La messagerie avec le conseiller est dans un autre onglet du bas, « Messages ».
  void _ecrireAuConseiller() {
    _store.dispatch(HandleDeepLinkAction(NouveauMessageDeepLink(), DeepLinkOrigin.inAppNavigation));
  }

  void _ajouterService(PocAssistantService service) {
    // Un second toucher, pendant que le plan se relit, n'ajoute pas l'action deux fois.
    if (!_ajoutsEnAttente.add(service.id)) return;
    final tacheDuReferentiel = pocAssistantTacheDuReferentiel(service);
    if (service.id == pocAssistantSmvId) {
      ModeDemoPlanAction.instance.ajouterObjectif({
        ...pocAssistantSmvObjectif,
        "actions": [pocAssistantSmvTache],
      });
    } else if (tacheDuReferentiel != null) {
      _ajouterAuPlan(service, tacheDuReferentiel);
    } else {
      ModeDemoPlanAction.instance.restaurerTache(service.id);
    }
    _rafraichirLePlan();
    _assistant.serviceAjoute();
  }

  /// Essai « Albert » : une action du référentiel absente du plan de la démo va en tête de l'objectif de son thème.
  /// Si le plan n'a pas cet objectif, l'assistant le crée, avec cette seule action.
  void _ajouterAuPlan(PocAssistantService service, Map<String, dynamic> tache) {
    final theme = service.theme;
    if (theme == null) return;
    final objectif = _contexte().objectifDuTheme(theme);
    if (objectif != null && !objectif.id.startsWith(pocAssistantPrefixeObjectifAlbert)) {
      ModeDemoPlanAction.instance.ajouterTache(theme, tache);
      return;
    }
    ModeDemoPlanAction.instance.ajouterObjectif({
      "id": "$pocAssistantPrefixeObjectifAlbert$theme",
      "titre": service.titreObjectif ?? service.libelle,
      "theme": theme,
      "actions": [tache],
    });
  }

  void _ajouterObjectif(PocAssistantObjectifPropose objectif) {
    if (objectif.id == pocAssistantObjectifEmploiId) {
      ModeDemoPlanAction.instance.ajouterObjectif(pocAssistantObjectifEmploi);
    }
    _rafraichirLePlan();
    _assistant.objectifAjoute(objectif);
  }

  void _annulerRetrait(PocAssistantLigneSysteme ligne) {
    final actionId = ligne.actionAnnulable;
    if (actionId == null) return;
    _ajoutsEnAttente.add(actionId);
    ModeDemoPlanAction.instance.restaurerTache(actionId);
    _rafraichirLePlan();
    _assistant.retraitAnnule(ligne);
  }

  void _donnerAvis(int messageId, bool utile) {
    _assistant.donnerAvis(messageId, utile: utile);
    // A11y : rien ne change à l'écran que l'icône ; le remerciement est annoncé.
    if (_assistant.avis(messageId) != null) A11yUtils.announce(PocAssistantTextes.merciAvis);
  }

  Future<void> _ouvrirOffre(PocAssistantOffre offre) {
    return Navigator.of(context).push(OffreEmploiDetailsPage.materialPageRoute(offre.id, fromAlternance: false));
  }

  Future<void> _voirToutesLesOffres() {
    return Navigator.of(context).push(RechercheOffreEmploiPage.materialPageRoute(onlyAlternance: false));
  }

  Future<void> _ouvrirEvenement(String evenementId) {
    return Navigator.of(context).push(EvenementEmploiDetailsPage.materialPageRoute(evenementId));
  }

  /// La carte d'une recherche ouvre l'écran de recherche de l'application : déjà rempli quand l'app connaît la
  /// commune (voir lumo_recherche.dart), vide sinon.
  Future<void> _ouvrirRecherche(PocAssistantRechercheComprise recherche) async {
    pocLumoLancerRecherche(_store, recherche);
    await _ouvrirEcran(recherche.type.ecran);
  }

  /// « Créer une alerte » (maquette A3) : la fenêtre d'alerte de l'app, remplie avec la recherche de la carte. C'est
  /// l'app qui crée l'alerte, quand le jeune confirme ; Lumo ne dit jamais de lui-même qu'elle existe.
  Future<void> _creerUneAlerte(PocAssistantRechercheComprise recherche) async {
    final store = _store;
    final requete = pocLumoRequeteEmploi(store, recherche);
    if (requete == null) return;
    // La fenêtre lit la recherche en cours de l'app : on la lance, puis on la retire à la fermeture.
    store.dispatch(RechercheRequestAction<EmploiCriteresRecherche, EmploiFiltresRecherche>(requete));
    await showPassEmploiBottomSheet<void>(
      context: context,
      builder: (_) => OffreEmploiAlerteBottomSheet(onlyAlternance: requete.criteres.rechercheType.isOnlyAlternance()),
    );
    store.dispatch(RechercheResetAction<OffreEmploi>());
  }

  bool _alertePossible(PocAssistantRechercheComprise recherche) {
    final store = _store;
    return !store.state.isInviteLoginMode() && pocLumoRequeteEmploi(store, recherche) != null;
  }

  /// Le message de relance part dans le presse-papiers : le jeune le colle où il veut, et l'envoie lui-même.
  Future<void> _copier(String message) async {
    try {
      await Clipboard.setData(ClipboardData(text: message));
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showSnackBarWithInformation(context, PocAssistantTextes.relanceCopie);
  }

  void _suggestion(PocAssistantSuggestion suggestion) {
    final recherche = suggestion.recherche;
    final cible = suggestion.cible;
    switch (suggestion.type) {
      case PocAssistantTypeSuggestion.offres:
        if (recherche != null) _ouvrirRecherche(recherche);
      case PocAssistantTypeSuggestion.relance:
        _assistant.preparerRelance(_contexte(), libelle: suggestion.action);
      case PocAssistantTypeSuggestion.evenement:
        if (cible != null) _ouvrirEvenement(cible);
    }
  }

  /// Vrai tant que le bonjour de Lumo est seul à l'écran (maquette O2).
  bool get _bonjourSeul {
    return !_assistant.conversationCommencee &&
        _assistant.fil.any((element) => element is PocAssistantMessageIa && element.humeur == LumoHumeur.bonjour);
  }

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, PocAssistantContexte>(
      converter: (store) => PocAssistantContexte.depuis(store.state),
      distinct: true,
      // Le plan relu contient l'action ajoutée : sa carte suit de nouveau le plan.
      onDidChange: (_, contexte) => _ajoutsEnAttente.removeWhere((id) => contexte.action(id) != null),
      builder: (context, contexte) => ListenableBuilder(
        listenable: _assistant,
        builder: (context, _) => Column(
          children: [
            Expanded(child: _fil(contexte)),
            PocAssistantSaisie(
              controller: _saisie,
              focusNode: _focusSaisie,
              enAttente: _assistant.recherche,
              onEnvoyer: (demande) => _assistant.demander(demande, _contexte()),
              // Essai « Albert » : une photo du CV pour avoir un avis. Pendant un entretien, le jeune répond au
              // recruteur : le bouton de la photo laisse sa place au champ, plus large pour écrire.
              avecPhoto: _assistant.albertActif && !_assistant.entretienEnCours,
              onPhoto: _joindreCv,
              enEntretien: _assistant.entretienEnCours,
              avecMention: !_bonjourSeul,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fil(PocAssistantContexte contexte) {
    final elements = _assistant.fil;
    final derniereReponse = elements.whereType<PocAssistantMessageIa>().lastOrNull;
    final premierJour = elements.whereType<PocAssistantJour>().firstOrNull;
    final presents = {for (final element in elements) element.id};
    _cles.removeWhere((id, _) => !presents.contains(id));
    const marges = EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s2w, DsfrSpacings.s2w, DsfrSpacings.s3v);
    // Comme une messagerie, le fil part du bas : un nouveau message s'y ajoute et le clavier ne cache pas le dernier.
    // Mais un fil court (le bonjour, « Pour toi ») reste calé en haut de l'écran, comme sur les maquettes.
    return LayoutBuilder(
      builder: (context, contraintes) => SingleChildScrollView(
        controller: _defilement,
        reverse: true,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const ClampingScrollPhysics(),
        padding: marges,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: contraintes.maxHeight.isFinite
                ? (contraintes.maxHeight - marges.vertical).clamp(0, double.infinity)
                : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _entreMessages,
            children: [
              for (final element in elements)
                KeyedSubtree(
                  key: _cles.putIfAbsent(element.id, GlobalKey.new),
                  child: _element(
                    element,
                    contexte,
                    derniere: identical(element, derniereReponse),
                    premierJour: identical(element, premierJour),
                  ),
                ),
              if (_assistant.recherche) PocAssistantRecherche(texte: _assistant.texteRecherche),
              ?_propositions(derniereReponse),
            ],
          ),
        ),
      ),
    );
  }

  /// Sous le fil : ce que le jeune peut toucher au lieu d'écrire. Les « options de question » du bonjour (maquette
  /// O2), les questions de « Pose ta question » (A1), ou des réponses rapides en tags (A3, R2, B1).
  Widget? _propositions(PocAssistantMessageIa? derniereReponse) {
    final choix = _assistant.choix;
    final enPlus = _assistant.choixEnPlus;
    if (choix.isEmpty && enPlus.isEmpty) return null;
    final titre = _assistant.titreChoix;
    final indice = _assistant.indiceChoix;
    final blocs = switch (_assistant.presentationChoix) {
      PocAssistantPresentationChoix.options => [
        // Sur la maquette, la question de Lumo est un second message, sous sa propre signature.
        LumoSignature(
          heure: derniereReponse == null ? null : PocAssistantConversation.heure(derniereReponse.date),
        ),
        if (titre != null) PocAssistantBulle(texte: titre, deMoi: false),
        if (choix.isNotEmpty) LumoOptionsDeQuestion(choix: choix, onChoix: _choisir),
        if (enPlus.isNotEmpty) PocAssistantChoixRapides(choix: enPlus, onChoix: _choisir),
        if (indice != null) LumoIndice(indice),
      ],
      PocAssistantPresentationChoix.poseTaQuestion => [
        const LumoTitreDePartie(
          titre: PocAssistantTextes.poseTaQuestion,
          aide: PocAssistantTextes.poseTaQuestionAide,
        ),
        PocAssistantChoixRapides(choix: [...choix, ...enPlus], onChoix: _choisir),
        LumoAideHumaine(onEcrire: _ecrireAuConseiller),
      ],
      PocAssistantPresentationChoix.tags => [
        if (choix.isNotEmpty) PocAssistantChoixRapides(choix: choix, titre: titre, onChoix: _choisir),
        if (indice != null) LumoIndice(indice),
        if (enPlus.isNotEmpty) PocAssistantChoixRapides(choix: enPlus, onChoix: _choisir),
        if (_assistant.aideHumaine) LumoAideHumaine(onEcrire: _ecrireAuConseiller),
      ],
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: _entreBlocs, children: blocs);
  }

  Widget _element(
    PocAssistantElement element,
    PocAssistantContexte contexte, {
    required bool derniere,
    required bool premierJour,
  }) {
    switch (element) {
      case PocAssistantJour(:final jour):
        final separateur = LumoSeparateurDeDate(libelle: _libelleDuJour(jour));
        if (!premierJour) return separateur;
        // En tête du fil : les réponses sont écrites par une IA (maquettes O2 et R2).
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _entreBlocs,
          children: [
            separateur,
            LumoNoteIa(onEnSavoirPlus: () => PocAssistantFenetreDonnees.show(context)),
          ],
        );
      case PocAssistantMessageJeune(:final texte, :final date, :final nonEnvoye):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsfrSpacings.s1v,
          children: [
            PocAssistantBulle(texte: texte, deMoi: true),
            if (nonEnvoye) PocAssistantLegende(heure: PocAssistantConversation.heure(date), nonEnvoye: true),
          ],
        );
      case PocAssistantPhotoJeune(:final image, :final date, :final nonEnvoye):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsfrSpacings.s1v,
          children: [
            PocAssistantPhotoBulle(image: image),
            if (nonEnvoye) PocAssistantLegende(heure: PocAssistantConversation.heure(date), nonEnvoye: true),
          ],
        );
      case PocAssistantMessageIa():
        return _messageDeLumo(element, contexte, derniere: derniere);
      case PocAssistantPourToi(:final suggestions):
        return LumoPourToi(
          suggestions: suggestions,
          onAction: _suggestion,
          onPlusTard: _assistant.ecarterSuggestion,
          onPourquoi: _assistant.expliquerSuggestion,
        );
      case PocAssistantLigneSysteme():
        return PocAssistantLigneSystemeVue(
          ligne: element,
          onAnnuler: element.actionAnnulable == null ? null : () => _annulerRetrait(element),
        );
      case PocAssistantMessageSecurite(:final date):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _entreBlocs,
          children: [
            LumoSignature(
              nom: PocAssistantTextes.securiteSignature,
              heure: PocAssistantConversation.heure(date),
              avecVisage: false,
            ),
            PocAssistantBlocSecurite(
              onAppeler3114: () => _lancer('tel:3114'),
              onAppeler15: () => _lancer('tel:15'),
              onFilSante: () => _lancer(PocAssistantBlocSecurite.filSanteUrl),
              onEcrireConseiller: _ecrireAuConseiller,
            ),
          ],
        );
      case PocAssistantPanne():
        return PocAssistantAlertePanne(onReessayer: () => _assistant.reessayer(element, _contexte()));
    }
  }

  /// Un message de Lumo (maquettes O2, A3, O4, R2) : sa signature, son texte sans bulle, puis ce qui l'accompagne —
  /// les points clés, les cartes, les sources et « Cette réponse t'aide ? ».
  Widget _messageDeLumo(PocAssistantMessageIa message, PocAssistantContexte contexte, {required bool derniere}) {
    final bonjour = message.humeur == LumoHumeur.bonjour;
    // Les pouces notent une réponse qui propose quelque chose ; pas une simple phrase, ni une demande d'accord, ni
    // la première question d'un entretien (elle est fixe), ni un rappel que Lumo écrit de lui-même.
    // Essai « Albert » : toute réponse rédigée par Albert peut être notée, même sans carte.
    final avecAvis =
        message.parAlbert ||
        (!message.rappel &&
            message.pieces.isNotEmpty &&
            !message.pieces.any(
              (piece) =>
                  piece is PocAssistantPieceObjectif ||
                  piece is PocAssistantPieceQuestion ||
                  piece is PocAssistantPieceRappels,
            ));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _entreBlocs,
      children: [
        // Lumo dit bonjour en grand, au-dessus de son message (maquette O2).
        if (bonjour)
          const Align(
            alignment: Alignment.centerLeft,
            child: LumoMascotte(humeur: LumoHumeur.bonjour, taille: 72),
          ),
        LumoSignature(heure: PocAssistantConversation.heure(message.date), rappel: message.rappel),
        if (message.texte.isNotEmpty || message.titre != null)
          PocAssistantBulle(
            texte: message.texte,
            deMoi: false,
            annonce: derniere,
            titre: message.titre,
            humeur: bonjour ? null : message.humeur,
          ),
        if (message.points.isNotEmpty) LumoPointsCles(points: message.points),
        for (final piece in message.pieces) ..._piece(piece, contexte, derniere: derniere, rappel: message.rappel),
        if (message.sources.isNotEmpty) LumoSources(sources: message.sources),
        if (avecAvis)
          PocAssistantAvis(avis: _assistant.avis(message.id), onAvis: (utile) => _donnerAvis(message.id, utile)),
      ],
    );
  }

  List<Widget> _piece(
    PocAssistantPiece piece,
    PocAssistantContexte contexte, {
    required bool derniere,
    required bool rappel,
  }) {
    switch (piece) {
      case PocAssistantPieceAvisCv():
        return [PocAssistantCarteAvisCv(avis: piece)];
      case PocAssistantPieceQuestion(:final numero, :final sur, :final texte):
        // La question du recruteur est un texte de Lumo, annoncé comme sa réponse.
        return [
          PocAssistantBulle(
            texte: texte,
            deMoi: false,
            annonce: derniere,
            surtitre: PocAssistantTextes.entretienQuestion(numero, sur),
          ),
        ];
      case PocAssistantPieceBilanEntretien(:final bilan):
        return [PocAssistantCarteBilanEntretien(bilan: bilan)];
      case PocAssistantPieceService(:final service):
        return [
          PocAssistantCarteService(
            service: service,
            etat: _etat(service, contexte),
            onOuvrir: () => _ouvrirService(service),
            onFait: () => _declarer(service.id),
            onAjouter: () => _ajouterService(service),
          ),
        ];
      case PocAssistantPieceProgression():
        return [PocAssistantLigneProgression(piece)];
      case PocAssistantPieceOffres(:final offres):
        return [
          for (final offre in offres) PocAssistantCarteOffre(offre: offre, onTap: () => _ouvrirOffre(offre)),
          PocAssistantLienFil(
            libelle: PocAssistantTextes.voirToutesLesOffres,
            icone: DsfrIcons.systemArrowRightSLine,
            onTap: _voirToutesLesOffres,
          ),
        ];
      case PocAssistantPieceEvenement(:final evenement):
        return [PocAssistantCarteEvenement(evenement: evenement, onVoir: () => _ouvrirEvenement(evenement.id))];
      case PocAssistantPieceObjectif(:final objectif):
        return [
          PocAssistantCarteObjectif(
            objectif: objectif,
            reponse: _assistant.objectifRepondu(objectif.id),
            onAjouter: () => _ajouterObjectif(objectif),
            onRefuser: () => _assistant.objectifRefuse(objectif),
          ),
        ];
      case PocAssistantPieceTestMetiers():
        return [
          TuileTest(
            badge: const TagParcours(ParcoursMetiersTextes.tuileDansLApplication),
            avecFormes: false,
            onTap: () => ouvrirLeTest(context),
          ),
        ];
      case PocAssistantPieceRecherche(:final recherche):
        return [
          LumoCarteRecherche(
            recherche: recherche,
            prete: pocLumoRecherchePrete(_store, recherche),
            rayonKm: pocLumoRayonKm(_store, recherche),
            onVoir: () => _ouvrirRecherche(recherche),
          ),
          // Sous une réponse (maquette A3), pas sous un rappel (maquette B1).
          if (!rappel && _alertePossible(recherche))
            Align(
              alignment: Alignment.centerLeft,
              child: DsfrButton(
                label: PocAssistantTextes.creerUneAlerte,
                variant: DsfrButtonVariant.secondary,
                size: DsfrComponentSize.md,
                onPressed: () => _creerUneAlerte(recherche),
              ),
            ),
        ];
      case PocAssistantPieceRappels():
        return [
          LumoPropositionRappels(
            reponse: _assistant.rappelsRepondus,
            onOui: () => _assistant.repondreAuxRappels(oui: true),
            onNon: () => _assistant.repondreAuxRappels(oui: false),
          ),
        ];
      case PocAssistantPieceRelance():
        return [LumoCarteRelance(relance: piece, onCopier: () => _copier(piece.message))];
    }
  }

  // L'état d'une carte suit le plan : une action déclarée ailleurs passe à « Fait », une action retirée peut être
  // ajoutée de nouveau.
  PocAssistantEtatService _etat(PocAssistantService service, PocAssistantContexte contexte) {
    final action = contexte.action(service.id);
    if (action == null) {
      return _ajoutsEnAttente.contains(service.id)
          ? PocAssistantEtatService.dansLePlan
          : PocAssistantEtatService.aAjouter;
    }
    return action.done ? PocAssistantEtatService.fait : PocAssistantEtatService.dansLePlan;
  }

  String _libelleDuJour(int jour) {
    final ecart = _assistant.jour - jour;
    if (ecart <= 0) return PocAssistantTextes.aujourdhui;
    if (ecart == 1) return PocAssistantTextes.hier;
    final date = clock.now().subtract(Duration(days: ecart)).toDayOfWeekWithFullMonth();
    return date.isEmpty ? date : date[0].toUpperCase() + date.substring(1);
  }
}
