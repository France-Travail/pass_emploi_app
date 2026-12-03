import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_orientation/pages/ce_que_jaime_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/poc_widgets.dart';

/// « Chercher un métier » (maquette F-MetierEnTete) : le jeune a déjà un métier en tête et le cherche par son nom
/// parmi les métiers de ROME (en démo, ceux qui ont une fiche).
class ChercherMetierPage extends StatefulWidget {
  const ChercherMetierPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: routeChercherMetier),
      builder: (_) => const ChercherMetierPage(),
    );
  }

  @override
  State<ChercherMetierPage> createState() => _ChercherMetierPageState();
}

class _ChercherMetierPageState extends State<ChercherMetierPage> {
  // Au-delà, le jeune précise sa recherche.
  static const _maximum = 30;

  final _recherche = TextEditingController();
  late final bool _demo = modeDemo(context);
  late Future<List<RomeMetierResume>> _metiers = metiersDuReferentiel(demo: _demo);
  RetraitAnnulable? _retrait;

  @override
  void initState() {
    super.initState();
    chargerMesPistes(context);
    _recherche.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mention = DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 14);
    return ParcoursScaffold(
      entete: EnteteParcours(onRetour: () => Navigator.maybePop(context)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, 0, DsfrSpacings.s2w, DsfrSpacings.s3w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TitreParcours(ParcoursMetiersTextes.chercherUnMetier),
            const SizedBox(height: DsfrSpacings.s2w),
            DsfrSearchBar(
              hintText: ParcoursMetiersTextes.chercherChamp,
              controller: _recherche,
              onSearch: () => FocusScope.of(context).unfocus(),
            ),
            if (_demo) ...[const SizedBox(height: DsfrSpacings.s1w), const NoteParcours(ParcoursMetiersTextes.chercherDemo)],
            if (_retrait case final retrait?) ...[
              const SizedBox(height: DsfrSpacings.s2w),
              AlerteRetrait(
                retrait: retrait,
                onAnnuler: () {
                  retrait.annuler();
                  setState(() => _retrait = null);
                },
              ),
            ],
            PocFuture<List<RomeMetierResume>>(
              future: _metiers,
              padding: const EdgeInsets.only(top: DsfrSpacings.s2w),
              onRetry: () => setState(() => _metiers = metiersDuReferentiel(demo: _demo)),
              builder: (context, metiers) {
                final recherche = _normaliser(_recherche.text);
                if (recherche.length < 2) return const SizedBox.shrink();
                final trouves = _trouver(metiers, recherche);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    Semantics(
                      liveRegion: true,
                      child: Text(ParcoursMetiersTextes.chercherNombre(trouves.length), style: mention),
                    ),
                    const SizedBox(height: 4),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final metier in trouves.take(_maximum))
                            _Resultat(metier: metier, onTap: () => _ouvrir(metier)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: DsfrSpacings.s3w),
            Text(ParcoursMetiersTextes.chercherAide, style: mention),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: DsfrButton(
                label: ParcoursMetiersTextes.choisirCeQueJaime,
                variant: DsfrButtonVariant.secondary,
                size: DsfrComponentSize.md,
                onPressed: () => Navigator.push(context, CeQueJaimePage.route()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ouvrir(RomeMetierResume metier) async {
    setState(() => _retrait = null);
    final retrait = await ouvrirLaFiche(context, metier);
    if (mounted && retrait != null) setState(() => _retrait = retrait);
  }

  // Les métiers dont le nom commence par la recherche d'abord, puis ceux qui la contiennent.
  static List<RomeMetierResume> _trouver(List<RomeMetierResume> metiers, String recherche) {
    final trouves = [
      for (final metier in metiers)
        if (_normaliser(metier.libelle).contains(recherche)) metier,
    ];
    int rang(RomeMetierResume metier) => _normaliser(metier.libelle).startsWith(recherche) ? 0 : 1;
    return trouves..sort((a, b) {
      final ecart = rang(a).compareTo(rang(b));
      return ecart != 0 ? ecart : a.libelle.compareTo(b.libelle);
    });
  }
}

// « Boulangère », « boulangere » et « BOULANGÈRE » se valent.
String _normaliser(String texte) {
  const accents = {
    'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', //
    'ç': 'c',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
    'î': 'i', 'ï': 'i', 'í': 'i', //
    'ô': 'o', 'ö': 'o', 'ó': 'o', //
    'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u', //
    'ÿ': 'y', 'œ': 'oe', 'æ': 'ae', '’': '\'',
  };
  final minuscules = texte.toLowerCase().trim();
  final resultat = StringBuffer();
  for (final lettre in minuscules.split('')) {
    resultat.write(accents[lettre] ?? lettre);
  }
  return resultat.toString().replaceAll(RegExp(r'\s+'), ' ');
}

class _Resultat extends StatelessWidget {
  const _Resultat({required this.metier, required this.onTap});

  final RomeMetierResume metier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s1w),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      metier.libelle,
                      style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context))
                          .copyWith(height: 24 / 16),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ExcludeSemantics(
                    child: Icon(
                      DsfrIcons.systemArrowRightSLine,
                      size: 20,
                      color: DsfrColorDecisions.textActionHighBlueFrance(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
