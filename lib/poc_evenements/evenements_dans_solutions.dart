import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/pages/events_tab_page.dart';
import 'package:pass_emploi_app/poc_evenements/poc_evenements_strings.dart';
import 'package:pass_emploi_app/presentation/events/event_tab_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_profil_card.dart';

// Mode démo, maquettes Lumo du 11/12/2026 : « Événements » n'est plus dans la barre du bas. En attendant que les
// événements trouvent leur place dans Solutions, un bloc en tête de Solutions ouvre les pages de l'ancien onglet,
// telles quelles. Les liens internes vers les événements passent par la même page.

/// Les pages de l'ancien onglet « Événements », ouvertes par-dessus Solutions avec une barre de titre et un retour.
MaterialPageRoute<void> pocEvenementsRoute({EventTab? onglet}) {
  return MaterialPageRoute<void>(
    settings: const RouteSettings(name: 'solutions/evenements'),
    builder: (context) => EventsTabPage(initialTab: onglet, avecRetour: true),
  );
}

/// En tête de Solutions, le bloc « Événements WIP ». Rien hors du mode démo.
class PocEvenementsBlocSolutions extends StatelessWidget {
  const PocEvenementsBlocSolutions({super.key});

  @override
  Widget build(BuildContext context) {
    final demo = StoreProvider.of<AppState>(context, listen: false).state.demoState;
    if (!demo) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: DsfrSpacings.s3v),
      child: PocEvenementsTuile(onTap: () => Navigator.of(context).push(pocEvenementsRoute())),
    );
  }
}

/// La tuile, à toucher sur toute sa largeur : le pictogramme des événements, le titre et son tag « WIP », une phrase
/// d'explication et un chevron.
class PocEvenementsTuile extends StatefulWidget {
  const PocEvenementsTuile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<PocEvenementsTuile> createState() => _PocEvenementsTuileState();
}

class _PocEvenementsTuileState extends State<PocEvenementsTuile> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    const rayon = BorderRadius.all(Radius.circular(DsfrSpacings.s1v));
    final bleu = DsfrColorDecisions.textTitleBlueFrance(context);
    // A11y : un seul bouton, au nom lisible (« WIP » y est dit en toutes lettres), et le contour DSFR au focus clavier.
    return Semantics(
      container: true,
      button: true,
      label: PocEvenementsStrings.blocSolutionsA11y,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: DsfrFocusWidget(
        isFocused: _focus,
        borderRadius: rayon,
        child: Material(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
          shape: RoundedRectangleBorder(
            borderRadius: rayon,
            side: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            focusColor: DsfrColorDecisions.backgroundTransparent(context),
            onFocusChange: (focus) => setState(() => _focus = focus),
            child: Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s3v),
              child: Row(
                children: [
                  DsfrProfilCardIcon(
                    icon: DsfrIcons.businessCalendarEventLine,
                    backgroundColor: DsfrColorDecisions.backgroundAltBlueFrance(context),
                  ),
                  const SizedBox(width: DsfrSpacings.s3v),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: DsfrSpacings.s1w,
                          runSpacing: DsfrSpacings.s1v,
                          children: [
                            Text(PocEvenementsStrings.blocSolutionsTitre, style: DsfrTextStyle.bodyMdBold(color: bleu)),
                            DsfrTag(
                              label: PocEvenementsStrings.blocSolutionsTag,
                              size: DsfrComponentSize.sm,
                              backgroundColor: DsfrColorDecisions.backgroundContrastGrey(context),
                              textColor: DsfrColorDecisions.textLabelGrey(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: DsfrSpacings.s1v),
                        Text(
                          PocEvenementsStrings.blocSolutionsTexte,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s3v),
                  Icon(DsfrIcons.systemArrowRightSLine, size: DsfrSpacings.s2w, color: bleu),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un lien interne vers les événements, en mode démo : Solutions s'affiche, puis la page des événements s'ouvre
/// par-dessus. [ouvrir] n'est lu qu'une fois, au premier affichage.
class PocEvenementsOuvertureAuto extends StatefulWidget {
  const PocEvenementsOuvertureAuto({super.key, required this.ouvrir, this.onglet, required this.child});

  final bool ouvrir;
  final EventTab? onglet;
  final Widget child;

  @override
  State<PocEvenementsOuvertureAuto> createState() => _PocEvenementsOuvertureAutoState();
}

class _PocEvenementsOuvertureAutoState extends State<PocEvenementsOuvertureAuto> {
  @override
  void initState() {
    super.initState();
    if (!widget.ouvrir) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).push(pocEvenementsRoute(onglet: widget.onglet));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
