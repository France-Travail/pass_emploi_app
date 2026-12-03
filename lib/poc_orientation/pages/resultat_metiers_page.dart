import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/marche_travail.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/ce_que_jaime_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/partage_conseiller.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/feuilles_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/poc_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';

/// Les métiers proposés (maquettes C-Resultat, C-Coeurs, F-Varie) : après le test, ou après « Ce que j'aime » quand
/// [themes] est donné. Le jeune touche le cœur de ceux qui le tentent ; les autres restent « À découvrir ».
class ResultatMetiersPage extends StatefulWidget {
  const ResultatMetiersPage({super.key, this.themes});

  // Les codes ROME des thèmes choisis dans « Ce que j'aime ». null : le résultat du test.
  final List<String>? themes;

  static Route<void> route({List<String>? themes}) {
    return MaterialPageRoute(
      settings: const RouteSettings(name: routeResultat),
      builder: (_) => ResultatMetiersPage(themes: themes),
    );
  }

  @override
  State<ResultatMetiersPage> createState() => _ResultatMetiersPageState();
}

class _Donnees {
  _Donnees({required this.demo, required this.marche, this.referentiel = const [], this.parTheme = const []});

  final bool demo;
  final MarcheTravail? marche;
  final List<RomeMetierResume> referentiel;
  final List<List<RomeMetierResume>> parTheme;
}

class _ResultatMetiersPageState extends State<ResultatMetiersPage> {
  late Future<_Donnees> _chargement = _charger();
  final _defilement = ScrollController();

  // Tous les métiers montrés sur cet écran (« Voir 6 autres métiers » ne les propose plus).
  final _montres = <String>{};
  List<RomeMetierResume> _metiers = const [];

  // Goûts variés : la famille de chaque métier, pour « Parce que tu aimes créer ».
  Map<String, Riasec> _familles = const {};
  RiasecProfil? _profil;
  bool _resteDesMetiers = false;
  int _proposition = 0;
  RetraitAnnulable? _retrait;

  bool get _depuisLesThemes => widget.themes != null;

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  Future<_Donnees> _charger() async {
    final state = StoreProvider.of<AppState>(context, listen: false).state;
    final demo = state.demoState;
    // Après la construction de l'écran : changer de compte prévient les autres écrans qui écoutent les pistes.
    await Future<void>.value();
    await MesPistes.instance.ouvrirSession(jeune: state.userId(), demo: demo);
    final marche = await chargerMarche(state).catchError((_) => null);
    final themes = widget.themes;
    final donnees = themes != null
        ? _Donnees(demo: demo, marche: marche, parTheme: await metiersDesThemes(themes, demo: demo))
        : _Donnees(demo: demo, marche: marche, referentiel: await metiersDuReferentiel(demo: demo));
    _proposer(donnees);
    return donnees;
  }

  // Calcule les 6 métiers (ou 3 métiers variés) et les range dans « À découvrir ». Un nouveau résultat remplace les
  // métiers que le précédent avait proposés ; « Voir 6 autres métiers » ajoute les suivants.
  void _proposer(_Donnees donnees, {bool autres = false}) {
    final etat = MesPistes.instance.value;
    final themes = widget.themes;
    final List<RomeMetierResume> metiers;
    final String detail;
    var familles = <String, Riasec>{};
    if (themes != null) {
      metiers = metiersDesCentres(donnees.parTheme, etat, dejaMontres: _montres);
      detail = ParcoursMetiersTextes.listeNaturelle(nomsDesThemes(themes));
    } else {
      final profil = etat.profilRiasec ?? RiasecProfil.depuisScores(const {});
      _profil = profil;
      if (profil.estPlat) {
        final varies = metiersVaries(profil, donnees.referentiel, etat, dejaMontres: _montres);
        metiers = [for (final varie in varies) varie.metier];
        familles = {for (final varie in varies) varie.metier.code: varie.famille};
      } else {
        metiers = metiersDuTest(profil, donnees.referentiel, etat, dejaMontres: _montres);
      }
      detail = ParcoursMetiersTextes.listeNaturelle([for (final famille in profil.dominants) famille.nom]);
    }
    MesPistes.instance.ajouterADecouvrir(
      themes != null ? SourceAjout.centresInteret : SourceAjout.test,
      metiers,
      detail,
      remplacer: !autres,
    );
    _montres.addAll(metiers.map((metier) => metier.code));
    _metiers = metiers;
    _familles = familles;
    _proposition++;
    _resteDesMetiers = _ilResteDesMetiers(donnees);
  }

  bool _ilResteDesMetiers(_Donnees donnees) {
    final etat = MesPistes.instance.value;
    final profil = _profil;
    if (_depuisLesThemes) return metiersDesCentres(donnees.parTheme, etat, dejaMontres: _montres).isNotEmpty;
    if (profil == null) return false;
    return profil.estPlat
        ? metiersVaries(profil, donnees.referentiel, etat, dejaMontres: _montres).isNotEmpty
        : metiersDuTest(profil, donnees.referentiel, etat, dejaMontres: _montres).isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) fermerLesPropositions(context);
      },
      child: ParcoursScaffold(
        entete: EnteteParcours(
          droite: LienFermer(label: ParcoursMetiersTextes.fermer, onTap: () => fermerLesPropositions(context)),
        ),
        body: PocFuture<_Donnees>(
          future: _chargement,
          padding: const EdgeInsets.all(DsfrSpacings.s2w),
          onRetry: () => setState(() => _chargement = _charger()),
          builder: (context, donnees) => ValueListenableBuilder<MesPistesEtat>(
            valueListenable: MesPistes.instance,
            builder: (context, etat, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _liste(context, donnees, etat)),
                if (_retrait case final retrait?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, 0, DsfrSpacings.s2w, 12),
                    child: AlerteRetrait(
                      retrait: retrait,
                      onAnnuler: () {
                        retrait.annuler();
                        setState(() => _retrait = null);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        bas: ValueListenableBuilder<MesPistesEtat>(
          valueListenable: MesPistes.instance,
          builder: (context, etat, _) {
            final gardes = _montres.where((code) => etat.piste(code)?.avis == AvisMetier.meTente).length;
            return BlocBas(
              children: [
                DsfrButton(
                  label: gardes == 0
                      ? ParcoursMetiersTextes.choisisAuMoinsUn
                      : ParcoursMetiersTextes.continuerAvec(gardes),
                  icon: gardes == 0 ? null : DsfrIcons.systemArrowRightLine,
                  iconLocation: DsfrButtonIconLocation.right,
                  variant: DsfrButtonVariant.primary,
                  size: DsfrComponentSize.lg,
                  onPressed: gardes == 0 ? null : () => ouvrirMesMetiersApresLesPropositions(context),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _liste(BuildContext context, _Donnees donnees, MesPistesEtat etat) {
    final profil = _profil;
    final varie = !_depuisLesThemes && (profil?.estPlat ?? false);
    final visibles = [
      for (final metier in _metiers)
        if (etat.piste(metier.code)?.avis != AvisMetier.pasPourMoi) metier,
    ];
    return SingleChildScrollView(
      controller: _defilement,
      padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, 0, DsfrSpacings.s2w, DsfrSpacings.s3w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BadgeParcours(ParcoursMetiersTextes.pret, style: StyleBadge.pret),
          const SizedBox(height: 12),
          AutoFocusA11y(key: ValueKey(_proposition), child: _titre(profil)),
          const SizedBox(height: 12),
          if (_metiers.isEmpty)
            _Paragraphe(texte: ParcoursMetiersTextes.aucunMetierTrouve)
          else if (varie)
            _Paragraphe(texte: ParcoursMetiersTextes.introVarie)
          else
            _Paragraphe(
              texte: ParcoursMetiersTextes.introVoici,
              gras: _depuisLesThemes
                  ? ParcoursMetiersTextes.introThemesGras(_metiers.length)
                  : ParcoursMetiersTextes.introTestGras(_metiers.length),
              suite: _depuisLesThemes
                  ? '${ParcoursMetiersTextes.introThemesSuite}${ParcoursMetiersTextes.introCoeur}'
                  : ParcoursMetiersTextes.introCoeur,
            ),
          if (!_depuisLesThemes && profil != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: DsfrLink(
                  label: ParcoursMetiersTextes.pourquoiCesMetiers,
                  icon: DsfrIcons.systemArrowRightSLine,
                  iconPosition: DsfrLinkIconPosition.end,
                  size: DsfrComponentSize.sm,
                  onTap: () => afficherPourquoiCesMetiers(context, profil),
                ),
              ),
            )
          else
            const SizedBox(height: DsfrSpacings.s2w),
          for (final metier in visibles) ...[
            CarteMetier(
              key: ValueKey(metier.code),
              metier: metier,
              garde: etat.piste(metier.code)?.avis == AvisMetier.meTente,
              marche: donnees.marche,
              demo: donnees.demo,
              pourquoi: switch (_familles[metier.code]) {
                final famille? => PourquoiMetier(null, ParcoursMetiersTextes.parceQueTuAimes(famille)),
                null => null,
              },
              onCoeur: () => _coeur(metier, etat),
              onOuvrir: () => _ouvrir(metier),
            ),
            const SizedBox(height: 12),
          ],
          if (varie)
            Padding(
              padding: const EdgeInsets.only(top: DsfrSpacings.s1w),
              child: TuileFine(
                titre: ParcoursMetiersTextes.envieDePreciser,
                texte: ParcoursMetiersTextes.envieDePreciserTexte,
                onTap: () => Navigator.push(context, CeQueJaimePage.route()),
              ),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: DsfrButton(
                label: ParcoursMetiersTextes.aucunNeMeTente,
                variant: DsfrButtonVariant.tertiaryWithoutBorder,
                size: DsfrComponentSize.md,
                onPressed: () => _aucunNeMeTente(donnees),
              ),
            ),
        ],
      ),
    );
  }

  Widget _titre(RiasecProfil? profil) {
    if (_depuisLesThemes) {
      return const PocTitreSurligne(
        debut: ParcoursMetiersTextes.themesTitreDebut,
        surligne: ParcoursMetiersTextes.themesTitreSurligne,
        fontSize: 28,
        lineHeight: 36,
      );
    }
    return PocTitreSurligne(
      debut: ParcoursMetiersTextes.tuAimes,
      surligne: profil == null || profil.estPlat
          ? ParcoursMetiersTextes.unPeuDeTout
          : ParcoursMetiersTextes.cequilAime(profil.dominants),
      fontSize: 28,
      lineHeight: 36,
    );
  }

  void _coeur(RomeMetierResume metier, MesPistesEtat etat) {
    setState(() => _retrait = null);
    etat.piste(metier.code)?.avis == AvisMetier.meTente
        ? MesPistes.instance.oublier(metier.code)
        : MesPistes.instance.meTente(metier);
  }

  Future<void> _ouvrir(RomeMetierResume metier) async {
    setState(() => _retrait = null);
    final retrait = await ouvrirLaFiche(context, metier, depuisUneProposition: true);
    if (mounted && retrait != null) setState(() => _retrait = retrait);
  }

  Future<void> _aucunNeMeTente(_Donnees donnees) async {
    setState(() => _retrait = null);
    final choix = await afficherAucunNeMeTente(
      context,
      depuisLesThemes: _depuisLesThemes,
      resteDesMetiers: _resteDesMetiers,
    );
    if (!mounted || choix == null) return;
    switch (choix) {
      case ChoixAucunNeMeTente.voirAutres:
        _proposer(donnees, autres: true);
        setState(() {});
        if (_defilement.hasClients) _defilement.jumpTo(0);
      case ChoixAucunNeMeTente.ceQueJaime:
        // Depuis « Ce que j'aime », on y revient pour choisir d'autres thèmes.
        _depuisLesThemes ? Navigator.pop(context) : Navigator.push(context, CeQueJaimePage.route());
      case ChoixAucunNeMeTente.conseiller:
        await afficherPartageConseiller(context, message: messageAucunNeMeTente(MesPistes.instance.value));
      case ChoixAucunNeMeTente.plusTard:
        fermerLesPropositions(context);
    }
  }
}

// « Voici 6 métiers qui te ressemblent. Touche le cœur… », avec la partie en gras.
class _Paragraphe extends StatelessWidget {
  const _Paragraphe({required this.texte, this.gras, this.suite});

  final String texte;
  final String? gras;
  final String? suite;

  @override
  Widget build(BuildContext context) {
    final style = DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 28 / 18);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: texte),
          if (gras case final gras?) TextSpan(text: gras, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (suite case final suite?) TextSpan(text: suite),
        ],
      ),
      style: style,
    );
  }
}
