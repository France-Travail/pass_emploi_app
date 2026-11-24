import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/criteres_recherche_persist/criteres_recherche_persist_state.dart';
import 'package:pass_emploi_app/features/onboarding_questionnaire/onboarding_questionnaire_state.dart';
import 'package:pass_emploi_app/models/location.dart';
import 'package:pass_emploi_app/poc_orientation/formations.dart';
import 'package:pass_emploi_app/poc_orientation/inserjeunes.dart';
import 'package:pass_emploi_app/poc_orientation/poc_orientation_strings.dart';
import 'package:pass_emploi_app/poc_orientation/poc_passerelles.dart';
import 'package:pass_emploi_app/poc_orientation/rome_api_client.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/carte_a_trier.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/poc_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/text_form_fields/location_autocomplete.dart';

// « Se former », tout dans l'app : les diplômes du métier (Onisep), l'alternance près de chez le jeune (catalogue de
// l'apprentissage), les formations pour adultes (Mon Compte Formation) et ce que deviennent les élèves (InserJeunes).
class FormationsMetierPage extends StatefulWidget {
  const FormationsMetierPage({super.key, required this.metier, this.fiche});

  final RomeMetierResume metier;

  // Sert seulement aux mots-clés d'InserJeunes : sans elle, la page la demande, ou se contente du nom du métier.
  final RomeFicheMetier? fiche;

  static Route<void> route(RomeMetierResume metier, {RomeFicheMetier? fiche}) {
    return MaterialPageRoute(builder: (_) => FormationsMetierPage(metier: metier, fiche: fiche));
  }

  @override
  State<FormationsMetierPage> createState() => _FormationsMetierPageState();
}

// La ville de recherche du questionnaire (sinon celle où il habite), quand le jeune n'a pas encore choisi de lieu.
Location? lieuDuQuestionnaire(AppState state) {
  final questionnaire = state.onboardingQuestionnaireState;
  final reponses = questionnaire is OnboardingQuestionnaireSuccessState ? questionnaire.answers : null;
  final commune = reponses?.villeRecherche ?? reponses?.habitation;
  if (commune == null) return null;
  return Location(
    libelle: commune.nom,
    code: commune.code,
    type: LocationType.COMMUNE,
    codePostal: commune.codePostal,
    latitude: commune.latitude,
    longitude: commune.longitude,
  );
}

class _FormationsMetierPageState extends State<FormationsMetierPage> {
  late final Future<List<String>> _motsCles = switch (widget.fiche) {
    final fiche? => Future.value(motsClesFormation(fiche)),
    null => RomeApiClient.instance
        .ficheMetier(widget.metier.code)
        .then(motsClesFormation, onError: (Object _) => motsClesDuLibelle(widget.metier.libelle)),
  };
  late final Future<List<DiplomeOnisep>> _diplomes = FormationsClient.instance.diplomes(widget.metier.code);
  Location? _lieu;
  bool _toutLeTerritoire = false;
  bool _modeDemo = false;
  bool _lieuInitialise = false;
  Future<List<FormationAlternance>>? _alternance;
  Future<List<FormationContinue>>? _continues;
  Future<List<FormationInserJeunes>>? _inserJeunes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lieuInitialise) return;
    _lieuInitialise = true;
    final store = StoreProvider.of<AppState>(context);
    _lieu = store.getLastLocationSelected(allowDepartment: true) ?? lieuDuQuestionnaire(store.state);
    _modeDemo = store.state.demoState;
    _charger();
  }

  void _charger() {
    final departement = departementDe(_lieu);
    final aUnLieu = departement != null || _modeDemo;
    _alternance = aUnLieu
        ? FormationsClient.instance.alternance(
            widget.metier.code,
            departement: departement,
            latitude: _lieu?.latitude,
            longitude: _lieu?.longitude,
            modeDemo: _modeDemo,
          )
        : null;
    _continues = aUnLieu
        ? FormationsClient.instance.continues(widget.metier.code, departement: departement, modeDemo: _modeDemo)
        : null;
    _inserJeunes = departement == null && !_toutLeTerritoire && !_modeDemo
        ? null
        : _motsCles.then(
            (motsCles) => InserJeunesClient.instance.formations(
              motsCles: motsCles,
              departement: _toutLeTerritoire ? null : departement,
              modeDemo: _modeDemo,
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final texte = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    final alternance = _alternance;
    final continues = _continues;
    final inserJeunes = _inserJeunes;
    return PocScaffold(
      titre: PocOrientationStrings.formationsTitre,
      body: ListView(
        padding: const EdgeInsets.all(DsfrSpacings.s2w),
        children: [
          Semantics(
            headingLevel: 1,
            child: Text(
              widget.metier.libelle,
              style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context)),
            ),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          Text(PocOrientationStrings.formationsIntro, style: texte),
          const SizedBox(height: DsfrSpacings.s4w),
          PocSectionTitre(PocOrientationStrings.formationsDiplomesTitre),
          const SizedBox(height: DsfrSpacings.s1w),
          PocFuture<List<DiplomeOnisep>>(
            future: _diplomes,
            onRetry: () {},
            builder: (context, diplomes) => _Liste<DiplomeOnisep>(
              elements: diplomes,
              vide: PocOrientationStrings.formationsDiplomesAucun,
              ligne: (diplome) => _LigneDiplome(diplome: diplome),
              source: PocOrientationStrings.formationsSourceOnisep,
            ),
          ),
          const SizedBox(height: DsfrSpacings.s4w),
          LocationAutocomplete(
            title: PocOrientationStrings.formationsLieu,
            hint: PocOrientationStrings.formationsLieuAide,
            initialValue: _lieu,
            onLocationSelected: (lieu) => setState(() {
              _lieu = lieu;
              _toutLeTerritoire = false;
              _charger();
            }),
          ),
          const SizedBox(height: DsfrSpacings.s3w),
          PocSectionTitre(PocOrientationStrings.formationsAlternanceTitre),
          const SizedBox(height: DsfrSpacings.s1w),
          Text(
            PocOrientationStrings.formationsAlternanceIntro,
            style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          if (alternance == null)
            Text(PocOrientationStrings.formationsChoisirLieu, style: texte)
          else
            PocFuture<List<FormationAlternance>>(
              future: alternance,
              onRetry: () => setState(_charger),
              builder: (context, formations) => _Liste<FormationAlternance>(
                elements: formations,
                vide: PocOrientationStrings.formationsAlternanceAucune,
                ligne: (formation) => _LigneAlternance(formation: formation),
                source: PocOrientationStrings.formationsSourceAlternance,
                demo: _modeDemo ? PocOrientationStrings.formationsDemo : null,
              ),
            ),
          const SizedBox(height: DsfrSpacings.s4w),
          PocSectionTitre(PocOrientationStrings.formationsContinuesTitre),
          const SizedBox(height: DsfrSpacings.s1w),
          Text(
            PocOrientationStrings.formationsContinuesIntro,
            style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          if (continues == null)
            Text(PocOrientationStrings.formationsChoisirLieu, style: texte)
          else
            PocFuture<List<FormationContinue>>(
              future: continues,
              onRetry: () => setState(_charger),
              builder: (context, formations) => _Liste<FormationContinue>(
                elements: formations,
                vide: PocOrientationStrings.formationsContinuesAucune,
                ligne: (formation) => _LigneFormationContinue(formation: formation),
                source: PocOrientationStrings.formationsSourceContinues,
                demo: _modeDemo ? PocOrientationStrings.formationsDemo : null,
              ),
            ),
          const SizedBox(height: DsfrSpacings.s4w),
          PocSectionTitre(PocOrientationStrings.formationsInserJeunesTitre),
          const SizedBox(height: DsfrSpacings.s1w),
          Text(
            PocOrientationStrings.formationsInserJeunesIntro,
            style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          if (inserJeunes == null) ...[
            Text(PocOrientationStrings.formationsChoisirLieu, style: texte),
            _boutonToutLeTerritoire(),
          ] else
            PocFuture<List<FormationInserJeunes>>(
              future: inserJeunes,
              onRetry: () => setState(_charger),
              builder: (context, resultats) => _resultatsInserJeunes(context, resultats),
            ),
        ],
      ),
    );
  }

  Widget _boutonToutLeTerritoire() {
    return Align(
      alignment: Alignment.centerLeft,
      child: DsfrButton(
        label: PocOrientationStrings.formationsToutLeTerritoire,
        variant: DsfrButtonVariant.tertiaryWithoutBorder,
        size: DsfrComponentSize.md,
        onPressed: () => setState(() {
          _toutLeTerritoire = true;
          _charger();
        }),
      ),
    );
  }

  Widget _resultatsInserJeunes(BuildContext context, List<FormationInserJeunes> formations) {
    if (formations.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            PocOrientationStrings.formationsAucune,
            style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
          ),
          if (!_toutLeTerritoire) _boutonToutLeTerritoire(),
        ],
      );
    }
    final parDiplome = <String, List<FormationInserJeunes>>{};
    for (final formation in formations) {
      parDiplome.putIfAbsent(formation.cleDiplome, () => []).add(formation);
    }
    final diplomes = parDiplome.values.toList()
      ..sort((a, b) {
        final ecart = a.first.rangDiplome.compareTo(b.first.rangDiplome);
        return ecart != 0 ? ecart : a.first.diplome.compareTo(b.first.diplome);
      });
    final annee = formations.map((formation) => formation.annee).reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final diplome in diplomes) ...[
          const SizedBox(height: DsfrSpacings.s1w),
          Semantics(
            headingLevel: 3,
            child: Text(
              diplome.first.diplome,
              style: DsfrTextStyle.bodyLgBold(color: DsfrColorDecisions.textTitleGrey(context)),
            ),
          ),
          for (final formation in diplome..sort(_resultatsPublieDabord)) _LigneInserJeunes(formation: formation),
          const SizedBox(height: DsfrSpacings.s2w),
        ],
        PocMention(PocOrientationStrings.formationsSource(annee)),
        if (_modeDemo) PocMention(PocOrientationStrings.formationsDemoInserJeunes),
      ],
    );
  }

  static int _resultatsPublieDabord(FormationInserJeunes a, FormationInserJeunes b) {
    if (a.aDesResultats != b.aDesResultats) return a.aDesResultats ? -1 : 1;
    final ecartEmploi = (b.tauxEmploi6Mois ?? -1).compareTo(a.tauxEmploi6Mois ?? -1);
    return ecartEmploi != 0 ? ecartEmploi : (b.tauxPoursuiteEtudes ?? -1).compareTo(a.tauxPoursuiteEtudes ?? -1);
  }
}

// Une liste courte (4 éléments), dépliable, avec sa source.
class _Liste<T> extends StatefulWidget {
  const _Liste({required this.elements, required this.vide, required this.ligne, required this.source, this.demo});

  final List<T> elements;
  final String vide;
  final Widget Function(T element) ligne;
  final String source;
  final String? demo;

  @override
  State<_Liste<T>> createState() => _ListeState<T>();
}

class _ListeState<T> extends State<_Liste<T>> {
  static const _visiblesAuDepart = 4;
  bool _tout = false;

  @override
  Widget build(BuildContext context) {
    final elements = widget.elements;
    if (elements.isEmpty) {
      return Text(widget.vide, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)));
    }
    final visibles = _tout ? elements : elements.take(_visiblesAuDepart).toList();
    final autres = elements.length - _visiblesAuDepart;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final element in visibles) widget.ligne(element),
        if (autres > 0 && !_tout)
          Align(
            alignment: Alignment.centerLeft,
            child: DsfrButton(
              label: PocOrientationStrings.formationsVoirPlus(autres),
              icon: DsfrIcons.systemArrowDownSLine,
              variant: DsfrButtonVariant.tertiaryWithoutBorder,
              size: DsfrComponentSize.md,
              onPressed: () => setState(() => _tout = true),
            ),
          ),
        const SizedBox(height: DsfrSpacings.s1w),
        PocMention(widget.source),
        if (widget.demo case final demo?) PocMention(demo),
      ],
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.titre, this.sousTitre, this.detail, this.actions = const []});

  final String titre;
  final String? sousTitre;
  final String? detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final mention = DsfrColorDecisions.textMentionGrey(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s2w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titre, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
            if (sousTitre case final sousTitre? when sousTitre.isNotEmpty) ...[
              const SizedBox(height: DsfrSpacings.s1v),
              Text(sousTitre, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))),
            ],
            if (detail case final detail? when detail.isNotEmpty) ...[
              const SizedBox(height: DsfrSpacings.s1v),
              Text(detail, style: DsfrTextStyle.bodySm(color: mention)),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: DsfrSpacings.s1w),
              Wrap(spacing: DsfrSpacings.s2w, runSpacing: DsfrSpacings.s1w, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}

class _LigneDiplome extends StatelessWidget {
  const _LigneDiplome({required this.diplome});

  final DiplomeOnisep diplome;

  @override
  Widget build(BuildContext context) {
    return _Ligne(
      titre: diplome.libelle,
      detail: PocOrientationStrings.formationsDiplome(diplome),
      actions: [
        DsfrButton(
          label: PocOrientationStrings.formationsEnSavoirPlus,
          icon: DsfrIcons.systemArrowRightSLine,
          iconLocation: DsfrButtonIconLocation.right,
          variant: DsfrButtonVariant.tertiaryWithoutBorder,
          size: DsfrComponentSize.sm,
          onPressed: () => ouvrirDansLApp(diplome.lien),
        ),
      ],
    );
  }
}

class _LigneAlternance extends StatelessWidget {
  const _LigneAlternance({required this.formation});

  final FormationAlternance formation;

  @override
  Widget build(BuildContext context) {
    return _Ligne(
      titre: intituleLisible(formation.intitule),
      sousTitre: formation.etablissement,
      detail: PocOrientationStrings.formationsAlternanceDetail(formation),
      actions: [
        if (formation.courriel case final courriel? when courriel.contains('@'))
          DsfrButton(
            label: PocOrientationStrings.formationsEcrireCfa,
            icon: DsfrIcons.businessMailLine,
            variant: DsfrButtonVariant.secondary,
            size: DsfrComponentSize.sm,
            onPressed: () => ouvrirMessagerie(courriel),
          ),
        if (formation.lien case final lien?)
          DsfrButton(
            label: PocOrientationStrings.formationsEnSavoirPlus,
            icon: DsfrIcons.systemArrowRightSLine,
            iconLocation: DsfrButtonIconLocation.right,
            variant: DsfrButtonVariant.tertiaryWithoutBorder,
            size: DsfrComponentSize.sm,
            onPressed: () => ouvrirDansLApp(lien),
          ),
      ],
    );
  }
}

class _LigneFormationContinue extends StatelessWidget {
  const _LigneFormationContinue({required this.formation});

  final FormationContinue formation;

  @override
  Widget build(BuildContext context) {
    return _Ligne(
      titre: formation.intitule,
      sousTitre: formation.organisme,
      detail: [
        PocOrientationStrings.formationsContinueDetail(formation, nombreFrancais),
        ?formation.niveau,
      ].where((morceau) => morceau.isNotEmpty).join('\n'),
    );
  }
}

class _LigneInserJeunes extends StatelessWidget {
  const _LigneInserJeunes({required this.formation});

  final FormationInserJeunes formation;

  @override
  Widget build(BuildContext context) {
    final chiffres = [
      if (formation.tauxEmploi6Mois case final taux?) PocOrientationStrings.formationsEmploi(taux.round()),
      if (formation.tauxPoursuiteEtudes case final taux? when taux > 0)
        PocOrientationStrings.formationsPoursuite(taux.round()),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s2w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formation.etablissement,
              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
            ),
            const SizedBox(height: DsfrSpacings.s1v),
            Text(
              formation.apprentissage
                  ? PocOrientationStrings.formationsApprentissage
                  : PocOrientationStrings.formationsLyceePro,
              style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
            ),
            const SizedBox(height: DsfrSpacings.s1w),
            if (chiffres.isEmpty)
              Text(
                PocOrientationStrings.formationsNonPublie,
                style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
              )
            else
              for (final chiffre in chiffres)
                Text(chiffre, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textActionHighBlueFrance(context))),
          ],
        ),
      ),
    );
  }
}
