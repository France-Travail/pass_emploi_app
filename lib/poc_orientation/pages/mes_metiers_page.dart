import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/pages/etre_accompagne/etre_accompagne_page.dart';
import 'package:pass_emploi_app/poc_orientation/donnees_parcours.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/partage_conseiller.dart';
import 'package:pass_emploi_app/poc_orientation/pistes_pour_toi.dart';
import 'package:pass_emploi_app/poc_orientation/poc_orientation_strings.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/faits_metier.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/feuilles_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_tertiary_navigation.dart';

/// « Mes métiers » (maquettes D-MesMetiers, E-ADecouvrir, F-PasPourMoi, F-SansConseiller) : les métiers qui le
/// tentent, avec leur prochaine étape, et ceux à découvrir (test, thèmes, conseiller, favoris…).
class MesMetiersPage extends StatefulWidget {
  const MesMetiersPage({super.key, this.aDecouvrir = false});

  // Ouvre l'onglet « À découvrir » plutôt que « Ça me tente ».
  final bool aDecouvrir;

  static Route<void> route({bool aDecouvrir = false}) {
    return MaterialPageRoute(
      settings: const RouteSettings(name: routeMesMetiers),
      builder: (_) => MesMetiersPage(aDecouvrir: aDecouvrir),
    );
  }

  @override
  State<MesMetiersPage> createState() => _MesMetiersPageState();
}

class _MesMetiersPageState extends State<MesMetiersPage> with SingleTickerProviderStateMixin {
  late final TabController _onglets = TabController(length: 2, vsync: this, initialIndex: widget.aDecouvrir ? 1 : 0);
  late final Future<DonneesParcours> _donnees;
  RetraitAnnulable? _retrait;

  @override
  void initState() {
    super.initState();
    chargerMesPistes(context);
    _donnees = chargerDonneesParcours(StoreProvider.of<AppState>(context, listen: false).state);
    demanderLesDonneesDuJeune(context);
    _onglets.addListener(_ongletChange);
  }

  @override
  void dispose() {
    _onglets
      ..removeListener(_ongletChange)
      ..dispose();
    super.dispose();
  }

  void _ongletChange() {
    if (_onglets.indexIsChanging) return;
    setState(() => _retrait = null);
  }

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, AppState>(
      converter: (store) => store.state,
      builder: (context, state) => FutureBuilder<DonneesParcours>(
        future: _donnees,
        builder: (context, snapshot) => ValueListenableBuilder<MesPistesEtat>(
          valueListenable: MesPistes.instance,
          builder: (context, etat, _) {
            final donnees = snapshot.data;
            final enChargement = donnees == null || donneesDuJeuneEnChargement(state);
            final aDecouvrir = enChargement ? const <PisteProposee>[] : metiersATrier(state, etat, donnees);
            final marche = marchePourLeJeune(state, donnees?.marche);
            final tentent = etat.quiTentent;
            return ParcoursScaffold(
              entete: EnteteParcours(onRetour: () => Navigator.maybePop(context)),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w),
                    child: TitreParcours(ParcoursMetiersTextes.mesMetiers),
                  ),
                  const SizedBox(height: 12),
                  DsfrTertiaryNavigation(
                    controller: _onglets,
                    labels: [
                      ParcoursMetiersTextes.ongletTentent(tentent.length),
                      enChargement
                          ? ParcoursMetiersTextes.ongletADecouvrirSansNombre
                          : ParcoursMetiersTextes.ongletADecouvrir(aDecouvrir.length),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _onglets,
                      children: [
                        _Liste(
                          vide: ParcoursMetiersTextes.videTentent,
                          cartes: [
                            for (final piste in tentent)
                              CarteMetier(
                                key: ValueKey(piste.code),
                                metier: piste.metier,
                                garde: true,
                                marche: marche,
                                demo: state.demoState,
                                prochaineEtape: prochaineEtapeDeLaPiste(piste),
                                onCoeur: () => _retirer(piste),
                                onOuvrir: () => _ouvrir(piste.metier),
                              ),
                          ],
                        ),
                        if (enChargement)
                          Center(child: CircularProgressIndicator(semanticsLabel: PocOrientationStrings.chargement))
                        else
                          _Liste(
                            vide: ParcoursMetiersTextes.videADecouvrir,
                            cartes: [
                              for (final proposee in aDecouvrir)
                                CarteMetier(
                                  key: ValueKey(proposee.metier.code),
                                  metier: proposee.metier,
                                  garde: false,
                                  marche: marche,
                                  demo: state.demoState,
                                  pourquoi: PourquoiMetier(
                                    iconeDeLaSource(proposee.raisons.first.source),
                                    proposee.raisons.first.texte,
                                  ),
                                  onCoeur: () => _garder(proposee.metier),
                                  onOuvrir: () => _ouvrir(proposee.metier),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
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
              bas: _onglets.index == 0
                  ? _BasTentent(etat: etat, avecConseiller: state.hasChat())
                  : _BasADecouvrir(etat: etat),
            );
          },
        ),
      ),
    );
  }

  void _garder(RomeMetierResume metier) {
    setState(() => _retrait = null);
    MesPistes.instance.meTente(metier);
  }

  // Le cœur d'un métier gardé le retire de la liste, avec « Annuler ».
  void _retirer(Piste piste) {
    final retrait = RetraitAnnulable(piste.metier, piste);
    MesPistes.instance.oublier(piste.code);
    setState(() => _retrait = retrait);
  }

  Future<void> _ouvrir(RomeMetierResume metier) async {
    setState(() => _retrait = null);
    final retrait = await ouvrirLaFiche(context, metier);
    if (mounted && retrait != null) setState(() => _retrait = retrait);
  }
}

// La prochaine étape d'un métier gardé, en bas de sa carte.
String prochaineEtapeDeLaPiste(Piste piste) => switch (piste.prochaineAction) {
  ActionPiste.lireFiche || ActionPiste.voirVideo => ParcoursMetiersTextes.commenceParLaVideo,
  ActionPiste.echangerAvecUnPro => ParcoursMetiersTextes.ensuitePro,
  ActionPiste.faireUneImmersion => ParcoursMetiersTextes.ensuiteImmersion,
  ActionPiste.regarderLesFormations => ParcoursMetiersTextes.ensuiteFormation,
  null => ParcoursMetiersTextes.ensuiteOffres,
};

class _Liste extends StatelessWidget {
  const _Liste({required this.vide, required this.cartes});

  final String vide;
  final List<Widget> cartes;

  @override
  Widget build(BuildContext context) {
    if (cartes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(DsfrSpacings.s2w),
        child: Text(
          vide,
          style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 16),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(DsfrSpacings.s2w),
      itemCount: cartes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) => cartes[index],
    );
  }
}

// « Ça me tente » : partager à son conseiller (ou, sans conseiller, trouver qui peut aider), d'autres idées.
class _BasTentent extends StatelessWidget {
  const _BasTentent({required this.etat, required this.avecConseiller});

  final MesPistesEtat etat;
  final bool avecConseiller;

  @override
  Widget build(BuildContext context) {
    return BlocBas(
      children: [
        if (!avecConseiller)
          TuileFine(
            titre: ParcoursMetiersTextes.envieDEnParler,
            texte: ParcoursMetiersTextes.envieDEnParlerTexte,
            onTap: () => Navigator.push(context, EtreAccompagnePage.materialPageRoute()),
          )
        else if (etat.quiTentent.isNotEmpty)
          DsfrButton(
            label: ParcoursMetiersTextes.partager,
            icon: DsfrIcons.businessSendPlaneLine,
            variant: DsfrButtonVariant.secondary,
            size: DsfrComponentSize.lg,
            onPressed: () => afficherPartageConseiller(context, message: messagePourLeConseiller(etat)),
          ),
        DsfrButton(
          label: ParcoursMetiersTextes.autresIdees,
          icon: DsfrIcons.systemSearchLine,
          variant: DsfrButtonVariant.tertiaryWithoutBorder,
          size: DsfrComponentSize.md,
          onPressed: () => afficherAutresIdees(context, aFaitLeTest: etat.profilRiasec != null),
        ),
      ],
    );
  }
}

class _BasADecouvrir extends StatelessWidget {
  const _BasADecouvrir({required this.etat});

  final MesPistesEtat etat;

  @override
  Widget build(BuildContext context) {
    return BlocBas(
      children: [
        DsfrButton(
          label: ParcoursMetiersTextes.autresIdees,
          icon: DsfrIcons.systemSearchLine,
          variant: DsfrButtonVariant.secondary,
          size: DsfrComponentSize.lg,
          onPressed: () => afficherAutresIdees(context, aFaitLeTest: etat.profilRiasec != null),
        ),
      ],
    );
  }
}
