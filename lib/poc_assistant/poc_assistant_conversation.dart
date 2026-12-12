import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_actions.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/pages/evenement_emploi/evenement_emploi_details_page.dart';
import 'package:pass_emploi_app/pages/offre_emploi/offre_emploi_details_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_emploi_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_immersion_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_service_civique_page.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_cartes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_donnees.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fenetres.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fil.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_intro.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_photo.dart';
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
import 'package:pass_emploi_app/widgets/chat/chat_day_section.dart';
import 'package:redux/redux.dart';

// POC « assistant IA » : le contenu de l'onglet « Lumo » (voir lumo_page.dart). La présentation à la première
// ouverture, puis la conversation. Ce fichier relie le fil à l'app : ouvrir un site ou un écran, demander « Tu as pu
// le faire ? », déclarer une action, en ajouter ou en retirer une du plan.

class PocAssistantOnglet extends StatelessWidget {
  const PocAssistantOnglet({super.key});

  @override
  Widget build(BuildContext context) {
    final assistant = PocAssistant.instance;
    return ListenableBuilder(
      listenable: assistant,
      builder: (context, _) => assistant.introVue
          ? const PocAssistantConversation()
          : PocAssistantIntro(onCestParti: assistant.accepterIntro),
    );
  }
}

class PocAssistantConversation extends StatefulWidget {
  const PocAssistantConversation({super.key});

  /// Ouvre un site ou lance un appel hors de l'application. Les tests le remplacent.
  static Future<bool> Function(String url) ouvrirLien = launchExternalUrl;

  @override
  State<PocAssistantConversation> createState() => _PocAssistantConversationState();
}

class _PocAssistantConversationState extends State<PocAssistantConversation> with WidgetsBindingObserver {
  final PocAssistant _assistant = PocAssistant.instance;
  final TextEditingController _saisie = TextEditingController();
  final FocusNode _focusSaisie = FocusNode();
  final ScrollController _defilement = ScrollController();

  int _nombreElements = 0;
  bool _recherche = false;
  bool _questionOuverte = false;
  bool _sortiDeLApp = false;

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

  // Un nouveau message ramène en bas du fil ; un avis donné sur une réponse plus haut ne fait pas défiler.
  void _surChangement() {
    final nombre = _assistant.fil.length;
    final recherche = _assistant.recherche;
    final nouveau = nombre != _nombreElements || recherche != _recherche;
    _nombreElements = nombre;
    _recherche = recherche;
    if (!nouveau || !mounted) return;
    // La conversation vient d'être effacée (réglages) : l'assistant redit bonjour.
    if (nombre == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _assistant.fil.isEmpty) _assistant.ouvrir(_contexte());
      });
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_defilement.hasClients || _defilement.offset <= 0) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _defilement.jumpTo(0);
      } else {
        _defilement.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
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

  /// Essai « Albert » : la carte de la recherche ouvre l'écran de recherche de l'application.
  Future<void> _ouvrirRecherche(PocAssistantRechercheComprise recherche) => _ouvrirEcran(recherche.type.ecran);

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
            ),
          ],
        ),
      ),
    );
  }

  Widget _fil(PocAssistantContexte contexte) {
    final elements = _assistant.fil;
    final derniereReponse = elements.whereType<PocAssistantMessageIa>().lastOrNull;
    final choix = _assistant.choix;
    // Comme la messagerie avec le conseiller : le fil part du bas, et le clavier se referme quand on le fait défiler.
    return SingleChildScrollView(
      controller: _defilement,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s2w, DsfrSpacings.s2w, DsfrSpacings.s3v),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsfrSpacings.s3v,
        children: [
          for (final element in elements)
            KeyedSubtree(
              key: ValueKey(element.id),
              child: _element(element, contexte, derniere: identical(element, derniereReponse)),
            ),
          if (_assistant.recherche) PocAssistantRecherche(texte: _assistant.texteRecherche),
          if (choix.isNotEmpty) PocAssistantChoixRapides(choix: choix, titre: _assistant.titreChoix, onChoix: _choisir),
        ],
      ),
    );
  }

  Widget _element(PocAssistantElement element, PocAssistantContexte contexte, {required bool derniere}) {
    switch (element) {
      case PocAssistantJour(:final jour):
        return ChatDaySection(dayLabel: _libelleDuJour(jour));
      case PocAssistantMessageJeune(:final texte, :final date, :final nonEnvoye):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsfrSpacings.s1v,
          children: [
            PocAssistantBulle(texte: texte, deMoi: true),
            PocAssistantLegende(heure: date.toHour(), nonEnvoye: nonEnvoye),
          ],
        );
      case PocAssistantPhotoJeune(:final image, :final date, :final nonEnvoye):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsfrSpacings.s1v,
          children: [
            PocAssistantPhotoBulle(image: image),
            PocAssistantLegende(heure: date.toHour(), nonEnvoye: nonEnvoye),
          ],
        );
      case PocAssistantMessageIa(:final id, :final texte, :final date, :final pieces, :final parAlbert):
        // Les pouces notent une réponse qui propose quelque chose ; pas une simple phrase, ni une demande d'accord, ni
        // la première question d'un entretien (elle est fixe).
        // Essai « Albert » : toute réponse rédigée par Albert peut être notée, même sans carte.
        final avecAvis =
            parAlbert ||
            (pieces.isNotEmpty &&
                !pieces.any((piece) => piece is PocAssistantPieceObjectif || piece is PocAssistantPieceQuestion));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsfrSpacings.s1w,
          children: [
            PocAssistantBulle(texte: texte, deMoi: false, annonce: derniere),
            for (final piece in pieces) ..._piece(piece, contexte, derniere: derniere),
            PocAssistantSignature(
              libelle: parAlbert ? PocAssistantTextes.signatureAlbert : PocAssistantTextes.signature,
              heure: date.toHour(),
              avis: _assistant.avis(id),
              onAvis: avecAvis ? (utile) => _donnerAvis(id, utile) : null,
            ),
          ],
        );
      case PocAssistantLigneSysteme():
        return PocAssistantLigneSystemeVue(
          ligne: element,
          onAnnuler: element.actionAnnulable == null ? null : () => _annulerRetrait(element),
        );
      case PocAssistantMessageSecurite(:final date):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsfrSpacings.s1v,
          children: [
            PocAssistantBlocSecurite(
              onAppeler3114: () => _lancer('tel:3114'),
              onAppeler15: () => _lancer('tel:15'),
              onFilSante: () => _lancer(PocAssistantBlocSecurite.filSanteUrl),
              onEcrireConseiller: _ecrireAuConseiller,
            ),
            PocAssistantSignature(
              libelle: PocAssistantTextes.securiteSignature,
              heure: date.toHour(),
              avecMarque: false,
            ),
          ],
        );
      case PocAssistantPanne():
        return PocAssistantAlertePanne(onReessayer: () => _assistant.reessayer(element, _contexte()));
    }
  }

  List<Widget> _piece(PocAssistantPiece piece, PocAssistantContexte contexte, {required bool derniere}) {
    switch (piece) {
      case PocAssistantPieceAvisCv():
        return [PocAssistantCarteAvisCv(avis: piece)];
      case PocAssistantPieceQuestion(:final numero, :final sur, :final texte):
        // La question du recruteur est une bulle de l'assistant, annoncée comme sa réponse.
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
        return [PocAssistantCarteRecherche(recherche: recherche, onVoir: () => _ouvrirRecherche(recherche))];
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
