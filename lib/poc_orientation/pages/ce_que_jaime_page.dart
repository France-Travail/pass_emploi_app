import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/resultat_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';

/// « Qu'est-ce que tu aimes ? » (maquette E-CeQueJaime) : jusqu'à 3 des 30 thèmes de ROME, puis les métiers qui vont
/// avec.
class CeQueJaimePage extends StatefulWidget {
  const CeQueJaimePage({super.key});

  static const maximum = 3;

  static Route<void> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: routeCeQueJaime),
      builder: (_) => const CeQueJaimePage(),
    );
  }

  @override
  State<CeQueJaimePage> createState() => _CeQueJaimePageState();
}

class _CeQueJaimePageState extends State<CeQueJaimePage> {
  // Les thèmes choisis la dernière fois sont déjà cochés.
  late final List<String> _choisis = [
    for (final (code, nom) in ParcoursMetiersTextes.themes)
      if (MesPistes.instance.value.centresInteret.contains(nom)) code,
  ].take(CeQueJaimePage.maximum).toList();

  @override
  void initState() {
    super.initState();
    chargerMesPistes(context);
  }

  @override
  Widget build(BuildContext context) {
    final complet = _choisis.length >= CeQueJaimePage.maximum;
    return ParcoursScaffold(
      entete: EnteteParcours(onRetour: () => Navigator.maybePop(context)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, 0, DsfrSpacings.s2w, DsfrSpacings.s3w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TitreParcours(ParcoursMetiersTextes.themesTitre),
            const SizedBox(height: DsfrSpacings.s1w),
            Text(
              ParcoursMetiersTextes.themesIntro,
              style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16),
            ),
            const SizedBox(height: 20),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: ParcoursMetiersTextes.themesGroupe,
              child: Wrap(
                spacing: DsfrSpacings.s1w,
                runSpacing: DsfrSpacings.s1w,
                children: [
                  for (final (code, nom) in ParcoursMetiersTextes.themes)
                    DsfrTag(
                      label: nom,
                      size: DsfrComponentSize.md,
                      isSelected: _choisis.contains(code),
                      // 3 thèmes au plus : les autres attendent qu'un thème soit retiré.
                      enabled: _choisis.contains(code) || !complet,
                      onSelectionChanged: (choisi) => setState(() {
                        choisi ? _choisis.add(code) : _choisis.remove(code);
                      }),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bas: BlocBas(
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              complet ? ParcoursMetiersTextes.themesMaximum : ParcoursMetiersTextes.themesChoisis(_choisis.length),
              textAlign: TextAlign.center,
              style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 14),
            ),
          ),
          DsfrButton(
            label: ParcoursMetiersTextes.voirLesMetiers,
            icon: DsfrIcons.systemArrowRightLine,
            iconLocation: DsfrButtonIconLocation.right,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.lg,
            onPressed: _choisis.isEmpty ? null : _voirLesMetiers,
          ),
        ],
      ),
    );
  }

  void _voirLesMetiers() {
    final codes = [..._choisis];
    MesPistes.instance.enregistrerCentresInteret(nomsDesThemes(codes));
    Navigator.push(context, ResultatMetiersPage.route(themes: codes));
  }
}
