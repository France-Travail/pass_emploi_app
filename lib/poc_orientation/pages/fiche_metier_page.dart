import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/poc_orientation/marche_travail.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/formations_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/poc_passerelles.dart';
import 'package:pass_emploi_app/poc_orientation/resume_metier.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_api_client.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/faits_metier.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/poc_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/pres_de_chez_toi.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

/// La fiche d'un métier. Pas encore gardé (maquette C-Fiche) : ce qu'on y fait, pourquoi il lui ressemble, s'il
/// recrute près de chez lui, puis « Pas pour moi » ou « Ça me tente ». Gardé (D-FicheGardee) : par où commencer.
class FicheMetierPage extends StatefulWidget {
  const FicheMetierPage({super.key, required this.metier, this.depuisUneProposition = false});

  final RomeMetierResume metier;

  // Ouverte depuis les métiers proposés : « Ça me tente » y ramène, comme « Pas pour moi ».
  final bool depuisUneProposition;

  static Route<AvisMetier> route(RomeMetierResume metier, {bool depuisUneProposition = false}) {
    return MaterialPageRoute(
      builder: (_) => FicheMetierPage(metier: metier, depuisUneProposition: depuisUneProposition),
    );
  }

  @override
  State<FicheMetierPage> createState() => _FicheMetierPageState();
}

class _DonneesFiche {
  const _DonneesFiche(this.fiche, this.marche);

  final RomeFicheMetier fiche;
  final MarcheTravail? marche;
}

class _FicheMetierPageState extends State<FicheMetierPage> {
  late Future<_DonneesFiche> _donnees = _charger();
  final _defilement = ScrollController();
  bool _ajouteAuPlan = false;
  RetraitAnnulable? _retrait;

  @override
  void initState() {
    super.initState();
    chargerMesPistes(context);
  }

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  Future<_DonneesFiche> _charger() async {
    final state = StoreProvider.of<AppState>(context, listen: false).state;
    final marche = chargerMarche(state).catchError((_) => null);
    return _DonneesFiche(await RomeApiClient.instance.ficheMetier(widget.metier.code), await marche);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MesPistesEtat>(
      valueListenable: MesPistes.instance,
      builder: (context, etat, _) {
        final piste = etat.piste(widget.metier.code);
        final gardee = piste?.avis == AvisMetier.meTente ? piste : null;
        return ParcoursScaffold(
          entete: EnteteParcours(
            onRetour: () => Navigator.maybePop(context),
            droite: gardee == null
                ? null
                : BoutonCoeur(actif: true, metier: widget.metier.libelle, onPressed: () => _retirer(gardee)),
          ),
          body: PocFuture<_DonneesFiche>(
            future: _donnees,
            padding: const EdgeInsets.all(DsfrSpacings.s2w),
            onRetry: () => setState(() => _donnees = _charger()),
            builder: (context, donnees) => SingleChildScrollView(
              controller: _defilement,
              padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, 0, DsfrSpacings.s2w, DsfrSpacings.s3w),
              child: gardee == null
                  ? _FicheADecider(donnees: donnees, profil: etat.profilRiasec, retrait: _alerteRetrait())
                  : _FicheGardee(
                      donnees: donnees,
                      piste: gardee,
                      profil: etat.profilRiasec,
                      ajouteAuPlan: _ajouteAuPlan,
                      onAjouterAuPlan: _ajouterAuPlan,
                    ),
            ),
          ),
          bas: gardee == null ? _BoutonsAvis(onPasPourMoi: _pasPourMoi, onCaMeTente: _caMeTente) : null,
        );
      },
    );
  }

  Widget? _alerteRetrait() {
    final retrait = _retrait;
    if (retrait == null) return null;
    return AlerteRetrait(
      retrait: retrait,
      onAnnuler: () {
        retrait.annuler();
        setState(() => _retrait = null);
      },
    );
  }

  void _caMeTente() {
    MesPistes.instance.meTente(widget.metier);
    if (widget.depuisUneProposition) {
      Navigator.pop(context, AvisMetier.meTente);
      return;
    }
    setState(() => _retrait = null);
    if (_defilement.hasClients) _defilement.jumpTo(0);
  }

  // L'écran d'avant montre « « Réceptionniste » est retiré de ta liste. Annuler ».
  void _pasPourMoi() {
    MesPistes.instance.pasPourMoi(widget.metier);
    Navigator.pop(context, AvisMetier.pasPourMoi);
  }

  void _retirer(Piste piste) {
    final retrait = RetraitAnnulable(widget.metier, piste);
    MesPistes.instance.oublier(piste.code);
    setState(() {
      _retrait = retrait;
      _ajouteAuPlan = false;
    });
  }

  void _ajouterAuPlan() {
    ajouterLaVideoAuPlan(context, widget.metier);
    setState(() => _ajouteAuPlan = true);
    if (_defilement.hasClients) _defilement.jumpTo(0);
  }
}

// Maquette C-Fiche : le métier en résumé, pour décider.
class _FicheADecider extends StatelessWidget {
  const _FicheADecider({required this.donnees, required this.profil, required this.retrait});

  final _DonneesFiche donnees;
  final RiasecProfil? profil;
  final Widget? retrait;

  @override
  Widget build(BuildContext context) {
    final fiche = donnees.fiche;
    final marche = donnees.marche;
    final chiffres = marche?.chiffres(fiche.code);
    final pourquoi = _pourquoiPourToi(fiche, profil);
    final conditions = conditionsMarquantes(fiche, maximum: 4);
    final presentation = fiche.enBref ?? phraseDuMetier(fiche);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (retrait != null) ...[retrait!, const SizedBox(height: DsfrSpacings.s2w)],
        TitreParcours(fiche.libelle),
        if (presentation != null) ...[
          const SizedBox(height: 12),
          Text(
            presentation,
            style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 28 / 18),
          ),
        ],
        if (conditions.isNotEmpty) ...[
          const SizedBox(height: DsfrSpacings.s2w),
          Wrap(
            spacing: DsfrSpacings.s1w,
            runSpacing: DsfrSpacings.s1w,
            children: [for (final condition in conditions) TagParcours(condition, grand: true)],
          ),
        ],
        if (pourquoi != null) ...[
          const SizedBox(height: DsfrSpacings.s4w),
          const SousTitreParcours(ParcoursMetiersTextes.pourquoiCeMetier),
          const SizedBox(height: 12),
          pourquoi,
        ],
        if (marche != null && chiffres != null) ...[
          const SizedBox(height: DsfrSpacings.s4w),
          SousTitreParcours(ParcoursMetiersTextes.autourDe(marche.ville)),
          const SizedBox(height: 12),
          _AutourDe(marche: marche, chiffres: chiffres),
        ],
        const SizedBox(height: 28),
        _Replier(
          children: [
            _quotidien(fiche),
            _commentYArriver(context, fiche),
            if (marche != null && chiffres != null)
              DsfrAccordion(
                headerLabel: ParcoursMetiersTextes.tousLesChiffres(marche.ville),
                body: _CorpsAccordeon(child: PresDeChezToi(fiche: fiche, marche: marche, avecTitre: false)),
              )
            else
              ?_presDeChezToi(context, fiche, marche),
          ],
        ),
      ],
    );
  }
}

// Maquettes D-FicheGardee et D-Ajoute : par où commencer, puis la suite.
class _FicheGardee extends StatelessWidget {
  const _FicheGardee({
    required this.donnees,
    required this.piste,
    required this.profil,
    required this.ajouteAuPlan,
    required this.onAjouterAuPlan,
  });

  final _DonneesFiche donnees;
  final Piste piste;
  final RiasecProfil? profil;
  final bool ajouteAuPlan;
  final VoidCallback onAjouterAuPlan;

  @override
  Widget build(BuildContext context) {
    final fiche = donnees.fiche;
    final marche = donnees.marche;
    final chiffres = marche?.chiffres(fiche.code);
    final etapes = _etapes(context, fiche, marche);
    final restantes = [
      for (final etape in etapes)
        if (etape.action == null || !piste.faites.contains(etape.action)) etape,
    ];
    final courante = restantes.first;
    final rienDeFait = courante == etapes.first;
    final pourquoi = _pourquoiPourToi(fiche, profil);
    final presentation = fiche.enBref ?? phraseDuMetier(fiche);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitreParcours(fiche.libelle),
        if (ajouteAuPlan) ...[
          const SizedBox(height: DsfrSpacings.s2w),
          AlerteParcours(
            succes: true,
            titre: ParcoursMetiersTextes.ajouteTitre,
            texte: ParcoursMetiersTextes.ajouteTexte,
            action: ParcoursMetiersTextes.voirMonPlan,
            onAction: () => revenirALAccueil(context),
          ),
        ],
        const SizedBox(height: DsfrSpacings.s3w),
        SousTitreParcours(rienDeFait ? ParcoursMetiersTextes.parOuCommencer : ParcoursMetiersTextes.prochaineEtape),
        const SizedBox(height: 12),
        _EtapeEnCours(
          etape: courante,
          ajout: courante.action == ActionPiste.voirVideo && peutAjouterAuPlan(StoreProvider.of<AppState>(context).state)
              ? _AjoutAuPlan(metier: fiche.resume, ajoute: ajouteAuPlan, onAjouter: onAjouterAuPlan)
              : null,
        ),
        if (restantes.length > 1) ...[
          const SizedBox(height: DsfrSpacings.s3w),
          Text(
            ParcoursMetiersTextes.ensuite,
            style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16),
          ),
          for (final etape in restantes.skip(1)) _EtapeSuivante(etape: etape),
        ],
        const SizedBox(height: DsfrSpacings.s4w),
        const SousTitreParcours(ParcoursMetiersTextes.leMetier),
        if (presentation != null) ...[
          const SizedBox(height: DsfrSpacings.s1w),
          Text(
            presentation,
            style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16),
          ),
        ],
        const SizedBox(height: 20),
        _Replier(
          children: [
            if (pourquoi != null)
              DsfrAccordion(headerLabel: ParcoursMetiersTextes.pourquoiCeMetier, body: _CorpsAccordeon(child: pourquoi)),
            if (marche != null && chiffres != null)
              DsfrAccordion(
                headerLabel: ParcoursMetiersTextes.offresEtSalaires(marche.ville),
                body: _CorpsAccordeon(child: _AutourDe(marche: marche, chiffres: chiffres)),
              )
            else
              ?_presDeChezToi(context, fiche, marche),
            _quotidien(fiche),
            _commentYArriver(context, fiche),
          ],
        ),
      ],
    );
  }

  // Les 5 étapes d'un métier qui tente : la vidéo, un pro, une immersion, la formation, puis les offres. Chaque
  // étape est cochée dès que le jeune l'ouvre ; la carte du métier montre la suivante.
  List<_Etape> _etapes(BuildContext context, RomeFicheMetier fiche, MarcheTravail? marche) {
    final metier = fiche.resume;
    void faire(ActionPiste action) => MesPistes.instance.marquer(fiche.code, action, faite: true);
    final offres = marche?.chiffres(fiche.code)?.offres12Mois;
    return [
      _Etape(
        numero: 1,
        action: ActionPiste.voirVideo,
        icone: DsfrIcons.mediaPlayCircleLine,
        titre: ParcoursMetiersTextes.videoTitre,
        detail: ParcoursMetiersTextes.videoDetail,
        bouton: ParcoursMetiersTextes.videoBouton,
        externe: true,
        ouvrir: () {
          faire(ActionPiste.voirVideo);
          ouvrirDansLApp(lienVideosMetier(metier));
        },
      ),
      _Etape(
        numero: 2,
        action: ActionPiste.echangerAvecUnPro,
        icone: DsfrIcons.communicationChat3Line,
        titre: ParcoursMetiersTextes.etapeProTitre,
        detail: ParcoursMetiersTextes.etapeProDetail,
        bouton: ParcoursMetiersTextes.etapeProBouton,
        externe: true,
        ouvrir: () {
          faire(ActionPiste.echangerAvecUnPro);
          ouvrirDansLApp(lienEchangerAvecUnPro(metier));
        },
      ),
      _Etape(
        numero: 3,
        action: ActionPiste.faireUneImmersion,
        icone: DsfrIcons.userTeamLine,
        titre: ParcoursMetiersTextes.etapeImmersionTitre,
        detail: ParcoursMetiersTextes.etapeImmersionDetail,
        bouton: ParcoursMetiersTextes.etapeImmersionBouton,
        ouvrir: () {
          faire(ActionPiste.faireUneImmersion);
          ouvrirRechercheImmersion(context, metier);
        },
      ),
      _Etape(
        numero: 4,
        action: ActionPiste.regarderLesFormations,
        icone: DsfrIcons.documentBook2Line,
        titre: ParcoursMetiersTextes.etapeFormationTitre,
        detail: ParcoursMetiersTextes.etapeFormationDetail,
        bouton: ParcoursMetiersTextes.etapeFormationBouton,
        ouvrir: () {
          faire(ActionPiste.regarderLesFormations);
          Navigator.push(context, FormationsMetierPage.route(metier, fiche: fiche));
        },
      ),
      _Etape(
        numero: 5,
        icone: DsfrIcons.businessBriefcaseLine,
        titre: ParcoursMetiersTextes.etapeOffresTitre,
        detail: ParcoursMetiersTextes.etapeOffresDetail(
          offres == null ? null : nombreFrancais(offres),
          marche?.ville,
        ),
        bouton: ParcoursMetiersTextes.etapeOffresBouton,
        ouvrir: () => ouvrirRechercheOffres(context, metier, alternance: false),
      ),
    ];
  }
}

class _Etape {
  const _Etape({
    required this.numero,
    required this.icone,
    required this.titre,
    required this.detail,
    required this.bouton,
    required this.ouvrir,
    this.action,
    this.externe = false,
  });

  final int numero;
  final IconData icone;
  final String titre;
  final String detail;
  final String bouton;
  final VoidCallback ouvrir;

  // null pour les offres : la dernière étape, toujours là.
  final ActionPiste? action;

  // Un site hors de l'application (ouvert dans le navigateur intégré).
  final bool externe;
}

// « Par où commencer ? » : l'étape en cours, dans un encadré bleu clair.
class _EtapeEnCours extends StatelessWidget {
  const _EtapeEnCours({required this.etape, this.ajout});

  final _Etape etape;
  final Widget? ajout;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.textActionHighBlueFrance(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundAltBlueFrance(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsfrSpacings.s2w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Semantics(
              container: true,
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: DsfrColorDecisions.backgroundDefaultGrey(context),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(etape.icone, size: 24, color: bleu),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          etape.titre,
                          style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                              .copyWith(height: 24 / 16),
                        ),
                        Text(
                          etape.detail,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                              .copyWith(height: 24 / 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            DsfrButton(
              label: etape.bouton,
              icon: etape.externe ? DsfrIcons.systemExternalLinkLine : DsfrIcons.systemArrowRightLine,
              iconLocation: DsfrButtonIconLocation.right,
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.md,
              onPressed: etape.ouvrir,
            ),
            ?ajout,
          ],
        ),
      ),
    );
  }
}

// « Ajouter à mon plan », puis le badge « Dans ton plan ».
class _AjoutAuPlan extends StatelessWidget {
  const _AjoutAuPlan({required this.metier, required this.ajoute, required this.onAjouter});

  final RomeMetierResume metier;
  final bool ajoute;
  final VoidCallback onAjouter;

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, bool>(
      converter: (store) => videoDansLePlan(store.state, metier.code),
      distinct: true,
      builder: (context, dansLePlan) {
        if (ajoute || dansLePlan) {
          return const Center(
            child: BadgeParcours(ParcoursMetiersTextes.dansTonPlan, style: StyleBadge.pret),
          );
        }
        return DsfrButton(
          label: ParcoursMetiersTextes.ajouterAuPlan,
          icon: DsfrIcons.systemAddLine,
          variant: DsfrButtonVariant.secondary,
          size: DsfrComponentSize.md,
          onPressed: onAjouter,
        );
      },
    );
  }
}

// « Ensuite » : les étapes suivantes, numérotées.
class _EtapeSuivante extends StatelessWidget {
  const _EtapeSuivante({required this.etape});

  final _Etape etape;

  @override
  Widget build(BuildContext context) {
    final bleu = DsfrColorDecisions.textActionHighBlueFrance(context);
    return Semantics(
      button: true,
      label: ParcoursMetiersTextes.etapeNumero(etape.numero, etape.titre, etape.detail),
      excludeSemantics: true,
      onTap: etape.ouvrir,
      child: InkWell(
        onTap: etape.ouvrir,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s1w),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
                    ),
                    child: Text(
                      '${etape.numero}',
                      style: DsfrTextStyle.bodySmBold(color: DsfrColorDecisions.textDefaultGrey(context))
                          .copyWith(height: 24 / 14),
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s2w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          etape.titre,
                          style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                              .copyWith(height: 24 / 16),
                        ),
                        Text(
                          etape.detail,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                              .copyWith(height: 24 / 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s1w),
                  Icon(etape.externe ? DsfrIcons.systemExternalLinkLine : DsfrIcons.systemArrowRightSLine, size: 20, color: bleu),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// « Pas pour moi » et « Ça me tente », côte à côte (l'un sous l'autre quand le texte est agrandi).
class _BoutonsAvis extends StatelessWidget {
  const _BoutonsAvis({required this.onPasPourMoi, required this.onCaMeTente});

  final VoidCallback onPasPourMoi;
  final VoidCallback onCaMeTente;

  @override
  Widget build(BuildContext context) {
    final pasPourMoi = DsfrButton(
      label: ParcoursMetiersTextes.pasPourMoi,
      variant: DsfrButtonVariant.secondary,
      size: DsfrComponentSize.lg,
      onPressed: onPasPourMoi,
    );
    final caMeTente = DsfrButton(
      label: ParcoursMetiersTextes.caMeTente,
      icon: DsfrIcons.healthHeartFill,
      variant: DsfrButtonVariant.primary,
      size: DsfrComponentSize.lg,
      onPressed: onCaMeTente,
    );
    final agrandi = MediaQuery.textScalerOf(context).scale(16) > 24;
    return BlocBas(
      children: [
        if (agrandi) ...[caMeTente, pasPourMoi]
        else
          Row(
            spacing: 12,
            children: [Expanded(child: pasPourMoi), Expanded(child: caMeTente)],
          ),
      ],
    );
  }
}

// « Autour de Lille » : offres en un an, salaire proposé, part des CDI, et la source.
class _AutourDe extends StatelessWidget {
  const _AutourDe({required this.marche, required this.chiffres});

  final MarcheTravail marche;
  final ChiffresMetier chiffres;

  @override
  Widget build(BuildContext context) {
    final faits = [
      if (chiffres.offres12Mois case final offres?)
        (DsfrIcons.businessBriefcaseLine, ParcoursMetiersTextes.offresEnUnAn(nombreFrancais(offres))),
      if ((chiffres.salaireMin, chiffres.salaireMax) case (final min?, final max?))
        (
          DsfrIcons.financeMoneyEuroCircleLine,
          ParcoursMetiersTextes.salairePropose(nombreFrancais(min), nombreFrancais(max)),
        ),
      if (chiffres.partCdi case final cdi?) (DsfrIcons.documentFileTextLine, ParcoursMetiersTextes.partCdi(cdi)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        for (final (icone, texte) in faits)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              ExcludeSemantics(
                child: Icon(icone, size: 24, color: DsfrColorDecisions.textActionHighBlueFrance(context)),
              ),
              Expanded(
                child: Text(
                  texte,
                  style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16),
                ),
              ),
            ],
          ),
        NoteParcours(ParcoursMetiersTextes.source(marche.nomTerritoire)),
      ],
    );
  }
}

class _Replier extends StatelessWidget {
  const _Replier({required this.children});

  final List<DsfrAccordion> children;

  @override
  Widget build(BuildContext context) => DsfrAccordionsGroup(values: children);
}

class _CorpsAccordeon extends StatelessWidget {
  const _CorpsAccordeon({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(bottom: DsfrSpacings.s2w), child: child);
  }
}

DsfrAccordion _quotidien(RomeFicheMetier fiche) {
  return DsfrAccordion(
    headerLabel: ParcoursMetiersTextes.auQuotidien,
    body: _CorpsAccordeon(
      child: fiche.auQuotidien.isEmpty ? _Paragraphes([?fiche.enBref]) : PocPuces(fiche.auQuotidien),
    ),
  );
}

DsfrAccordion _commentYArriver(BuildContext context, RomeFicheMetier fiche) {
  return DsfrAccordion(
    headerLabel: ParcoursMetiersTextes.commentYArriver,
    body: _CorpsAccordeon(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Paragraphes(fiche.acces),
          Align(
            alignment: Alignment.centerLeft,
            child: DsfrButton(
              label: ParcoursMetiersTextes.etapeFormationTitre,
              icon: DsfrIcons.systemArrowRightSLine,
              iconLocation: DsfrButtonIconLocation.right,
              variant: DsfrButtonVariant.tertiaryWithoutBorder,
              size: DsfrComponentSize.md,
              onPressed: () => Navigator.push(context, FormationsMetierPage.route(fiche.resume, fiche: fiche)),
            ),
          ),
        ],
      ),
    ),
  );
}

// Sans les chiffres de la démo : le lien vers la page Data Emploi du métier, pour le département du jeune.
DsfrAccordion? _presDeChezToi(BuildContext context, RomeFicheMetier fiche, MarcheTravail? marche) {
  final lien = lienDataEmploiPourLeJeune(StoreProvider.of<AppState>(context).state, marche, fiche.code);
  if (lien == null) return null;
  return DsfrAccordion(
    headerLabel: ParcoursMetiersTextes.presDeChezToi,
    body: _CorpsAccordeon(child: PresDeChezToi(fiche: fiche, marche: marche, avecTitre: false)),
  );
}

class _Paragraphes extends StatelessWidget {
  const _Paragraphes(this.lignes);

  final List<String> lignes;

  @override
  Widget build(BuildContext context) {
    final style = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final ligne in lignes)
          Padding(padding: const EdgeInsets.only(bottom: DsfrSpacings.s1w), child: Text(ligne, style: style)),
      ],
    );
  }
}

// « Dans ce métier, on aide les autres et on organise. Aider les autres, c'est ce que tu as préféré dans tes choix. »
// Seulement après le test, et pour un métier qui a une famille de goûts.
Widget? _pourquoiPourToi(RomeFicheMetier fiche, RiasecProfil? profil) {
  if (profil == null) return null;
  final familles = famillesDuMetier(fiche.riasecMajeur, fiche.riasecMineur);
  if (familles.isEmpty) return null;
  final prefere = profil.ordre.firstWhere(familles.contains);
  final suite = profil.estPlat
      ? null
      : prefere == profil.ordre.first
      ? ParcoursMetiersTextes.tonPrefere(prefere)
      : profil.dominants.contains(prefere)
      ? ParcoursMetiersTextes.aussiChoisi(prefere)
      : null;
  return _Surligne(
    spans: [
      const TextSpan(text: ParcoursMetiersTextes.dansCeMetier),
      for (final (index, famille) in familles.indexed) ...[
        if (index > 0) const TextSpan(text: ' et '),
        TextSpan(text: '${famille.dansCeMetier.$1} '),
        TextSpan(text: famille.dansCeMetier.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
      const TextSpan(text: '.'),
      if (suite != null) TextSpan(text: suite),
    ],
  );
}

// Le paragraphe mis en avant par un filet bleu à gauche (« Pourquoi ce métier pour toi ? »).
class _Surligne extends StatelessWidget {
  const _Surligne({required this.spans});

  final List<InlineSpan> spans;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: DsfrColors.blueFranceMain525, width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: DsfrSpacings.s2w),
        child: Text.rich(
          TextSpan(children: spans),
          style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16),
        ),
      ),
    );
  }
}
