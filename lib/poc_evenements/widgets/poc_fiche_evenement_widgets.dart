import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_details.dart';
import 'package:pass_emploi_app/pages/offre_emploi/offre_emploi_details_page.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/utils/launcher_utils.dart';
import 'package:pass_emploi_app/utils/platform.dart';
import 'package:pass_emploi_app/utils/uri_handler.dart';
import 'package:pass_emploi_app/widgets/a11y/a11y_bullet_list.dart';
import 'package:pass_emploi_app/widgets/offre_details/offre_details_section_title.dart';
import 'package:url_launcher/url_launcher.dart';

/// Section de la fiche : un titre, une phrase d'introduction facultative, puis une ligne par élément.
class PocSectionLignes extends StatelessWidget {
  const PocSectionLignes({super.key, required this.titre, required this.lignes, this.introduction});

  final String titre;
  final List<String> lignes;
  final String? introduction;

  @override
  Widget build(BuildContext context) {
    final introduction = this.introduction;
    return Padding(
      padding: const EdgeInsets.only(top: DsfrSpacings.s3w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OffreDetailsSectionTitle(titre),
          const SizedBox(height: DsfrSpacings.s2w),
          if (introduction != null) ...[
            Text(introduction, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textMentionGrey(context))),
            const SizedBox(height: DsfrSpacings.s1w),
          ],
          for (final (index, ligne) in lignes.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: DsfrSpacings.s1w),
              child: A11yListItem(index: index, count: lignes.length, text: ligne, child: _Puce(ligne)),
            ),
        ],
      ),
    );
  }
}

class PocSectionTexte extends StatelessWidget {
  const PocSectionTexte({super.key, required this.titre, required this.texte});

  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: DsfrSpacings.s3w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OffreDetailsSectionTitle(titre),
          const SizedBox(height: DsfrSpacings.s2w),
          Text(texte, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))),
        ],
      ),
    );
  }
}

/// Entreprises et structures présentes, avec un lien vers leur site quand France Travail le donne.
class PocEntreprisesPresentes extends StatelessWidget {
  const PocEntreprisesPresentes({super.key, required this.entreprises});

  final List<EvenementEmploiIntervenant> entreprises;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: DsfrSpacings.s3w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OffreDetailsSectionTitle(PocEvenementsStrings.entreprisesTitre),
          const SizedBox(height: DsfrSpacings.s2w),
          for (final (index, entreprise) in entreprises.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: DsfrSpacings.s1w),
              child: Row(
                children: [
                  Expanded(
                    child: A11yListItem(
                      index: index,
                      count: entreprises.length,
                      text: entreprise.nom,
                      child: _Puce(entreprise.nom),
                    ),
                  ),
                  if (entreprise.siteWeb != null)
                    Semantics(
                      link: true,
                      label: PocEvenementsStrings.voirLeSiteA11y(entreprise.nom),
                      excludeSemantics: true,
                      child: DsfrLink(
                        label: PocEvenementsStrings.voirLeSite,
                        icon: DsfrIcons.systemExternalLinkLine,
                        iconPosition: DsfrLinkIconPosition.end,
                        size: DsfrComponentSize.sm,
                        onTap: () => launchExternalUrl(entreprise.siteWeb!),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Offres d'emploi liées à l'événement : chacune ouvre sa fiche dans l'app.
class PocOffresLiees extends StatelessWidget {
  const PocOffresLiees({super.key, required this.offres});

  final List<EvenementEmploiOffreLiee> offres;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: DsfrSpacings.s3w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OffreDetailsSectionTitle(PocEvenementsStrings.offresTitre),
          const SizedBox(height: DsfrSpacings.s2w),
          for (final offre in offres)
            Padding(
              padding: const EdgeInsets.only(bottom: DsfrSpacings.s1w),
              child: _CarteOffreLiee(offre),
            ),
        ],
      ),
    );
  }
}

class _CarteOffreLiee extends StatelessWidget {
  const _CarteOffreLiee(this.offre);

  final EvenementEmploiOffreLiee offre;

  @override
  Widget build(BuildContext context) {
    final entreprise = offre.entreprise;
    final shape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(4)),
      side: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context)),
    );
    return Semantics(
      button: true,
      label: PocEvenementsStrings.offreA11y(offre.titre, entreprise),
      excludeSemantics: true,
      child: Material(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: shape,
          onTap: () => Navigator.of(context).push(
            OffreEmploiDetailsPage.materialPageRoute(offre.id, fromAlternance: false),
          ),
          child: Padding(
            padding: const EdgeInsets.all(DsfrSpacings.s3v),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offre.titre,
                        style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
                      ),
                      if (entreprise != null)
                        Text(
                          entreprise,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
                        ),
                    ],
                  ),
                ),
                Icon(DsfrIcons.systemArrowRightSLine, color: DsfrColorDecisions.textActionHighBlueFrance(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Organisé par » : organisateur, agence, ville de l'organisateur d'un événement en ligne, et l'itinéraire
/// vers un événement en présentiel.
class PocOrganisation extends StatelessWidget {
  const PocOrganisation({super.key, required this.lignes, required this.lieu, required this.itineraireAdresse});

  final List<String> lignes;
  final String lieu;
  final String? itineraireAdresse;

  @override
  Widget build(BuildContext context) {
    final itineraireAdresse = this.itineraireAdresse;
    return Padding(
      padding: const EdgeInsets.only(top: DsfrSpacings.s3w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OffreDetailsSectionTitle(PocEvenementsStrings.organiseParTitre),
          const SizedBox(height: DsfrSpacings.s2w),
          for (final ligne in lignes)
            Padding(
              padding: const EdgeInsets.only(bottom: DsfrSpacings.s1v),
              child: Text(ligne, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))),
            ),
          if (itineraireAdresse != null) ...[
            const SizedBox(height: DsfrSpacings.s1w),
            Semantics(
              button: true,
              label: PocEvenementsStrings.itineraireA11y(lieu.isEmpty ? itineraireAdresse : lieu),
              excludeSemantics: true,
              child: DsfrButton(
                label: PocEvenementsStrings.itineraire,
                icon: DsfrIcons.mapRoadMapLine,
                variant: DsfrButtonVariant.secondary,
                size: DsfrComponentSize.md,
                onPressed: () => launchUrl(
                  UriHandler().mapsUri(itineraireAdresse, PlatformUtils.getPlatform),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Puce extends StatelessWidget {
  const _Puce(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    final style = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('•  ', style: style),
        Expanded(child: Text(texte, style: style)),
      ],
    );
  }
}
