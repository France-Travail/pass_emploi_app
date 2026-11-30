import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_offres_emploi/filtres_poc_offres_emploi.dart';
import 'package:pass_emploi_app/poc_offres_emploi/poc_offres_emploi_strings.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_accessible_toggle_switch.dart';

const _toutesLesDates = 0;

/// « Trier les offres » et « Date de publication » : deux listes déroulantes, en tête des filtres.
class PocTriEtPublication extends StatelessWidget {
  const PocTriEtPublication({
    super.key,
    required this.filtres,
    required this.triProchesDisponible,
    required this.onChange,
  });

  final PocFiltresOffres filtres;
  final bool triProchesDisponible;
  final ValueChanged<PocFiltresOffres> onChange;

  @override
  Widget build(BuildContext context) {
    final tris = TriOffres.values.where((tri) => tri != TriOffres.proches || triProchesDisponible);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsfrSelect<TriOffres>(
          label: PocOffresEmploiStrings.trierTitre,
          initialSelection: tris.contains(filtres.tri) ? filtres.tri : TriOffres.recentes,
          dropdownMenuEntries: [for (final tri in tris) DropdownMenuEntry(value: tri, label: tri.libelle)],
          onSelected: (tri) => onChange(_copie(tri: tri ?? TriOffres.recentes)),
        ),
        const SizedBox(height: DsfrSpacings.s2w),
        DsfrSelect<int>(
          label: PocOffresEmploiStrings.publicationTitre,
          initialSelection: filtres.publieeDepuis ?? _toutesLesDates,
          dropdownMenuEntries: [
            const DropdownMenuEntry(value: _toutesLesDates, label: PocOffresEmploiStrings.publicationToutes),
            for (final jours in publieeDepuisValeurs)
              DropdownMenuEntry(value: jours, label: PocOffresEmploiStrings.publicationDepuis(jours)),
          ],
          onSelected: (jours) => onChange(
            _copie(publieeDepuis: jours == null || jours == _toutesLesDates ? null : jours, effacerPublication: true),
          ),
        ),
      ],
    );
  }

  PocFiltresOffres _copie({TriOffres? tri, int? publieeDepuis, bool effacerPublication = false}) {
    return PocFiltresOffres(
      tri: tri ?? filtres.tri,
      publieeDepuis: effacerPublication ? publieeDepuis : filtres.publieeDepuis,
      sansDiplomeNiExperience: filtres.sansDiplomeNiExperience,
    );
  }
}

/// Interrupteur « Métiers accessibles sans diplôme et sans expérience » (thème 17 de France Travail),
/// présenté comme l'interrupteur « Débutant accepté » au-dessus de lui.
class PocInterrupteurSansDiplome extends StatelessWidget {
  const PocInterrupteurSansDiplome({super.key, required this.actif, required this.onChange});

  final bool actif;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: DsfrColorDecisions.artworkDecorativeBlueFrance(context)),
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s3v, vertical: DsfrSpacings.s1w),
        child: DsfrAccessibleToggleSwitch(
          semanticsLabel: PocOffresEmploiStrings.sansDiplomeNiExperienceA11y(actif),
          label: PocOffresEmploiStrings.sansDiplomeNiExperience,
          labelLocation: DsfrToggleSwitchLabelLocation.right,
          value: actif,
          status: actif ? PocOffresEmploiStrings.oui : PocOffresEmploiStrings.non,
          onChanged: onChange,
        ),
      ),
    );
  }
}
