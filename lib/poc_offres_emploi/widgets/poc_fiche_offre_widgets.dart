import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_immersion_page.dart';
import 'package:pass_emploi_app/poc_offres_emploi/infos_offre.dart';
import 'package:pass_emploi_app/poc_offres_emploi/poc_offres_emploi_strings.dart';
import 'package:pass_emploi_app/poc_orientation/pages/fiche_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/widgets/a11y/a11y_bullet_list.dart';
import 'package:pass_emploi_app/widgets/offre_details/offre_details_section_title.dart';

/// « Conditions de travail » : conditions d'exercice, déplacements, avantages, salaire sans montant, postes.
/// Seules les lignes que France Travail renseigne s'affichent.
class PocConditionsDeTravail extends StatelessWidget {
  const PocConditionsDeTravail({super.key, required this.infos});

  final PocInfosOffre infos;

  @override
  Widget build(BuildContext context) {
    final lignes = [
      ...infos.conditionsExercice,
      if (infos.deplacements != null) '${PocOffresEmploiStrings.deplacements} : ${infos.deplacements}',
      if (infos.avantages.isNotEmpty) '${PocOffresEmploiStrings.avantages} : ${infos.avantages.join(', ')}',
      if (infos.salaireCommentaire != null) '${PocOffresEmploiStrings.salaire} : ${infos.salaireCommentaire}',
      if ((infos.nombrePostes ?? 0) > 1) PocOffresEmploiStrings.postesAPourvoir(infos.nombrePostes!),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OffreDetailsSectionTitle(PocOffresEmploiStrings.conditionsTitre),
        const SizedBox(height: DsfrSpacings.s2w),
        for (final (index, ligne) in lignes.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: DsfrSpacings.s1w),
            child: A11yListItem(index: index, count: lignes.length, text: ligne, child: _Puce(ligne)),
          ),
        const SizedBox(height: DsfrSpacings.s2w),
      ],
    );
  }
}

/// Secteur d'activité et taille de l'établissement, sous le nom de l'entreprise.
class PocSecteurEtTaille extends StatelessWidget {
  const PocSecteurEtTaille({super.key, required this.infos});

  final PocInfosOffre infos;

  @override
  Widget build(BuildContext context) {
    final lignes = [
      if (infos.secteur != null) '${PocOffresEmploiStrings.secteur} : ${infos.secteur}',
      if (infos.taille != null) '${PocOffresEmploiStrings.taille} : ${infos.taille}',
    ];
    if (lignes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: DsfrSpacings.s1v),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final ligne in lignes)
            Text(ligne, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context))),
        ],
      ),
    );
  }
}

/// « Le métier » : le métier de l'offre selon France Travail, et deux suites possibles.
class PocLeMetier extends StatelessWidget {
  const PocLeMetier({super.key, required this.metierLibelle, this.metierADecouvrir, this.onTesterEnImmersion});

  final String metierLibelle;
  final RomeMetierResume? metierADecouvrir;
  final void Function()? onTesterEnImmersion;

  @override
  Widget build(BuildContext context) {
    final metier = metierADecouvrir;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OffreDetailsSectionTitle(PocOffresEmploiStrings.metierTitre, size: OffreDetailsSectionTitleSize.headline6),
        const SizedBox(height: DsfrSpacings.s1w),
        Text(metierLibelle, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context))),
        if (metier != null)
          DsfrButton(
            label: PocOffresEmploiStrings.decouvrirMetier,
            icon: DsfrIcons.systemArrowRightSLine,
            iconLocation: DsfrButtonIconLocation.right,
            variant: DsfrButtonVariant.tertiaryWithoutBorder,
            size: DsfrComponentSize.md,
            onPressed: () => Navigator.push(context, FicheMetierPage.route(metier)),
          ),
        if (onTesterEnImmersion != null)
          DsfrButton(
            label: PocOffresEmploiStrings.testerEnImmersion,
            icon: DsfrIcons.systemArrowRightSLine,
            iconLocation: DsfrButtonIconLocation.right,
            variant: DsfrButtonVariant.tertiaryWithoutBorder,
            size: DsfrComponentSize.md,
            onPressed: () {
              onTesterEnImmersion!();
              Navigator.push(context, RechercheOffreImmersionPage.materialPageRoute());
            },
          ),
        const SizedBox(height: DsfrSpacings.s2w),
      ],
    );
  }
}

class _Puce extends StatelessWidget {
  const _Puce(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('•', style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
        const SizedBox(width: DsfrSpacings.s1w),
        Expanded(child: Text(texte, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)))),
      ],
    );
  }
}
