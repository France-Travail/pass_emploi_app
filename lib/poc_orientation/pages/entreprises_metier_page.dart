import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/criteres_recherche_persist/criteres_recherche_persist_state.dart';
import 'package:pass_emploi_app/models/location.dart';
import 'package:pass_emploi_app/poc_orientation/entreprises.dart';
import 'package:pass_emploi_app/poc_orientation/pages/formations_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/poc_orientation_strings.dart';
import 'package:pass_emploi_app/poc_orientation/rome_models.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/piste_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/poc_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/text_form_fields/location_autocomplete.dart';

// « Entreprises du métier » : les établissements proches, dans les secteurs qui embauchent le plus pour ce métier,
// pour une candidature spontanée.
class EntreprisesMetierPage extends StatefulWidget {
  const EntreprisesMetierPage({super.key, required this.metier});

  final RomeMetierResume metier;

  static Route<void> route(RomeMetierResume metier) {
    return MaterialPageRoute(builder: (_) => EntreprisesMetierPage(metier: metier));
  }

  @override
  State<EntreprisesMetierPage> createState() => _EntreprisesMetierPageState();
}

class _EntreprisesMetierPageState extends State<EntreprisesMetierPage> {
  Location? _lieu;
  bool _modeDemo = false;
  bool _initialise = false;
  Future<List<EntrepriseDuMetier>>? _entreprises;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialise) return;
    _initialise = true;
    final store = StoreProvider.of<AppState>(context);
    _modeDemo = store.state.demoState;
    _lieu = store.getLastLocationSelected() ?? lieuDuQuestionnaire(store.state);
    _charger();
  }

  void _charger() {
    final lieu = _lieu;
    _entreprises = _modeDemo || (lieu?.latitude != null && lieu?.longitude != null)
        ? EntreprisesClient.instance.entreprises(
            widget.metier.code,
            latitude: lieu?.latitude,
            longitude: lieu?.longitude,
            modeDemo: _modeDemo,
          )
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final entreprises = _entreprises;
    final texte = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    return PocScaffold(
      titre: PocOrientationStrings.entreprisesTitre,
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
          Text(PocOrientationStrings.entreprisesIntro, style: texte),
          ConseilFrein(PocOrientationStrings.entreprisesConseil),
          const SizedBox(height: DsfrSpacings.s3w),
          LocationAutocomplete(
            title: PocOrientationStrings.formationsLieu,
            hint: PocOrientationStrings.formationsLieuAide,
            initialValue: _lieu,
            onLocationSelected: (lieu) => setState(() {
              _lieu = lieu;
              _charger();
            }),
          ),
          const SizedBox(height: DsfrSpacings.s3w),
          if (entreprises == null)
            Text(PocOrientationStrings.entreprisesChoisirVille, style: texte)
          else
            PocFuture<List<EntrepriseDuMetier>>(
              future: entreprises,
              onRetry: () => setState(_charger),
              builder: (context, liste) => liste.isEmpty
                  ? Text(PocOrientationStrings.entreprisesAucune, style: texte)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [for (final entreprise in liste) _LigneEntreprise(entreprise: entreprise)],
                    ),
            ),
          const SizedBox(height: DsfrSpacings.s3w),
          PocMention(PocOrientationStrings.entreprisesSource),
          if (_modeDemo) PocMention(PocOrientationStrings.entreprisesDemo),
        ],
      ),
    );
  }
}

class _LigneEntreprise extends StatelessWidget {
  const _LigneEntreprise({required this.entreprise});

  final EntrepriseDuMetier entreprise;

  @override
  Widget build(BuildContext context) {
    final mention = DsfrColorDecisions.textMentionGrey(context);
    final detail = PocOrientationStrings.entreprisesDetail(entreprise);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s2w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(DsfrIcons.buildingsBuildingLine, size: 20, color: DsfrColorDecisions.textActionHighBlueFrance(context)),
            ),
            const SizedBox(width: DsfrSpacings.s1w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entreprise.nom, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
                  const SizedBox(height: DsfrSpacings.s1v),
                  Text(entreprise.secteur, style: DsfrTextStyle.bodySm(color: mention)),
                  const SizedBox(height: DsfrSpacings.s1v),
                  Text(entreprise.adresse, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: DsfrSpacings.s1v),
                    Text(detail, style: DsfrTextStyle.bodySm(color: mention)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
