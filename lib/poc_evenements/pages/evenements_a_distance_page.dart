import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/models/evenement_emploi/evenement_emploi_type.dart';
import 'package:pass_emploi_app/models/evenement_emploi/secteur_activite.dart';
import 'package:pass_emploi_app/poc_evenements/filtres_poc_evenements.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_client.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/presentation/checkbox_value_view_model.dart';
import 'package:pass_emploi_app/presentation/evenement_emploi/evenement_emploi_item_view_model.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/buttons/filter_button.dart';
import 'package:pass_emploi_app/widgets/cards/evenement_emploi_card.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/radio_list_tile.dart';
import 'package:pass_emploi_app/widgets/recherche/secteur_activite_selector.dart';
import 'package:pass_emploi_app/widgets/retry.dart';
import 'package:pass_emploi_app/widgets/tag_group.dart';

const _suivi = 'evenement_emploi/recherche_a_distance';
const _suiviFiltres = 'evenement_emploi/recherche_a_distance/filtres';

/// Onglet « À distance » du POC : les événements en ligne de toute la France, sans ville à saisir.
class EvenementsADistancePage extends StatefulWidget {
  const EvenementsADistancePage({super.key});

  @override
  State<EvenementsADistancePage> createState() => _EvenementsADistancePageState();
}

class _EvenementsADistancePageState extends State<EvenementsADistancePage> {
  PocFiltresADistance _filtres = const PocFiltresADistance();
  late Future<PocEvenementsADistance> _resultats;

  @override
  void initState() {
    super.initState();
    _resultats = PocEvenementsClient.instance.rechercherADistance(_filtres);
  }

  void _rechercher(PocFiltresADistance filtres) {
    setState(() {
      _filtres = filtres;
      _resultats = PocEvenementsClient.instance.rechercherADistance(filtres);
    });
  }

  Future<void> _ouvrirFiltres() async {
    final filtres = await showDsfrBottomSheet<PocFiltresADistance>(
      context: context,
      name: _suiviFiltres,
      builder: (context) => _FiltresADistance(initial: _filtres),
    );
    if (filtres != null && filtres != _filtres) _rechercher(filtres);
  }

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: _suivi,
      child: FutureBuilder<PocEvenementsADistance>(
        future: _resultats,
        builder: (context, snapshot) {
          final resultats = snapshot.data;
          return ListView(
            padding: const EdgeInsets.all(DsfrSpacings.s2w),
            children: [
              Text(
                PocEvenementsStrings.aDistanceIntro,
                style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textMentionGrey(context)),
              ),
              const SizedBox(height: DsfrSpacings.s2w),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        resultats == null ? '' : PocEvenementsStrings.aDistanceNombre(resultats.total),
                        style: DsfrTextStyle.bodyLgBold(color: DsfrColorDecisions.textTitleGrey(context)),
                      ),
                    ),
                  ),
                  DsfrButton(
                    label: PocEvenementsStrings.filtrer(_filtres.nombre),
                    icon: DsfrIcons.systemFilterLine,
                    variant: DsfrButtonVariant.secondary,
                    size: DsfrComponentSize.sm,
                    onPressed: _ouvrirFiltres,
                  ),
                ],
              ),
              const SizedBox(height: DsfrSpacings.s2w),
              if (snapshot.connectionState != ConnectionState.done)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(DsfrSpacings.s4w),
                    child: CircularProgressIndicator(
                      color: DsfrColorDecisions.backgroundActionHighBlueFrance(context),
                    ),
                  ),
                )
              else if (snapshot.hasError || resultats == null)
                Retry(PocEvenementsStrings.aDistanceErreur, () => _rechercher(_filtres))
              else if (resultats.evenements.isEmpty)
                Text(
                  PocEvenementsStrings.aDistanceVide,
                  style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
                )
              else
                for (final evenement in resultats.evenements)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DsfrSpacings.s2w),
                    child: EvenementEmploiCard(EvenementEmploiItemViewModel.create(evenement)),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _FiltresADistance extends StatefulWidget {
  const _FiltresADistance({required this.initial});

  final PocFiltresADistance initial;

  @override
  State<_FiltresADistance> createState() => _FiltresADistanceState();
}

class _FiltresADistanceState extends State<_FiltresADistance> {
  EvenementEmploiType? _type;
  SecteurActivite? _secteur;
  late List<PublicEvenement> _publics;
  late List<ObjectifEvenement> _objectifs;
  int _cle = 0;

  @override
  void initState() {
    super.initState();
    _type = widget.initial.type;
    _secteur = widget.initial.secteur;
    _publics = [...widget.initial.publics];
    _objectifs = [...widget.initial.objectifs];
  }

  void _effacer() {
    setState(() {
      _type = null;
      _secteur = null;
      _publics = [];
      _objectifs = [];
      _cle++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: _suiviFiltres,
      child: DsfrBottomSheet(
        actions: FilterButton(
          isEnabled: true,
          onPressed: () => Navigator.of(context).pop(
            PocFiltresADistance(type: _type, secteur: _secteur, publics: _publics, objectifs: _objectifs),
          ),
          onReset: _effacer,
        ),
        child: Column(
          key: ValueKey(_cle),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              headingLevel: 1,
              child: Text(
                PocEvenementsStrings.filtresADistanceTitre,
                style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
            ),
            const SizedBox(height: DsfrSpacings.s4w),
            SecteurActiviteSelector(
              initialValue: _secteur,
              onSecteurActiviteSelected: (secteur) => setState(() => _secteur = secteur),
            ),
            const SizedBox(height: DsfrSpacings.s4w),
            Semantics(
              headingLevel: 2,
              child: Text(
                Strings.evenementEmploiFiltresType,
                style: DsfrTextStyle.bodyXlBold(color: DsfrColorDecisions.textTitleGrey(context)),
              ),
            ),
            const SizedBox(height: DsfrSpacings.s2w),
            for (final type in [null, ...EvenementEmploiType.values])
              CustomRadioGroup<EvenementEmploiType?>(
                title: type?.label ?? Strings.evenementEmploiTypeAll,
                groupLabel: Strings.evenementEmploiFiltresType,
                value: type,
                groupValue: _type,
                onChanged: (valeur) => setState(() => _type = valeur),
              ),
            const SizedBox(height: DsfrSpacings.s4w),
            TagGroup<PublicEvenement>(
              title: PocEvenementsStrings.publicTitre,
              options: [
                for (final public in PublicEvenement.values)
                  CheckboxValueViewModel(
                    label: public.libelle,
                    value: public,
                    isInitiallyChecked: _publics.contains(public),
                  ),
              ],
              onSelectedOptionsUpdated: (options) {
                _publics = options.map((option) => option.value as PublicEvenement).toList();
              },
            ),
            const SizedBox(height: DsfrSpacings.s4w),
            TagGroup<ObjectifEvenement>(
              title: PocEvenementsStrings.objectifTitre,
              options: [
                for (final objectif in ObjectifEvenement.values)
                  CheckboxValueViewModel(
                    label: objectif.libelle,
                    value: objectif,
                    isInitiallyChecked: _objectifs.contains(objectif),
                  ),
              ],
              onSelectedOptionsUpdated: (options) {
                _objectifs = options.map((option) => option.value as ObjectifEvenement).toList();
              },
            ),
          ],
        ),
      ),
    );
  }
}
