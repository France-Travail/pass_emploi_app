import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fenetres.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

// Lumo, démarrage (maquette O1 du 11/12/2026) : la présentation de Lumo, dans une fenêtre du bas, à la première
// ouverture de son onglet. Qui il est (une IA, qui peut se tromper), ce qu'il garde (rien : la conversation s'efface
// chaque jour) et ce qu'il ne faut pas lui écrire. La même fenêtre se rouvre depuis les réglages de Lumo.

class PocLumoDemarrage extends StatelessWidget {
  const PocLumoDemarrage({super.key});

  static const nomDeRoute = 'assistant-ia/presentation';

  /// La fenêtre se referme par « C'est parti », par un geste vers le bas ou en touchant à côté.
  static Future<void> show(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: DsfrColorDecisions.backgroundTransparent(context),
      barrierColor: DsfrColorDecisions.backgroundOverlayGrey(context),
      barrierLabel: Strings.bottomSheetBarrierLabel,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      isScrollControlled: true,
      useSafeArea: true,
      routeSettings: const RouteSettings(name: nomDeRoute),
      builder: (context) => Theme(
        data: sombre ? PassEmploiTheme.darkData : PassEmploiTheme.data,
        child: const PocLumoDemarrage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const marge = DsfrSpacings.s3w;
    return Material(
      color: DsfrColorDecisions.backgroundDefaultGrey(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DsfrSpacings.s3w)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Poignee(),
            // A11y 8.2 : texte agrandi, le contenu défile et « C'est parti » reste visible.
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(marge, DsfrSpacings.s1w, marge, DsfrSpacings.s2w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: LumoMascotte(humeur: LumoHumeur.bonjour, taille: 72)),
                    const SizedBox(height: DsfrSpacings.s2w),
                    // A11y 7.1 / 10.2 : le titre de la fenêtre, lu en premier, sans son emoji.
                    AutoFocusA11y(
                      child: Semantics(
                        headingLevel: 1,
                        child: Text(
                          PocAssistantTextes.lumoSalut,
                          textAlign: TextAlign.center,
                          semanticsLabel: PocAssistantTextes.lumoSalut.removeEmojisForScreenReaders(),
                          // H4 mobile de la maquette : 22 / 28.
                          style: DsfrTextStyle.headline4(
                            color: DsfrColorDecisions.textTitleGrey(context),
                          ).copyWith(height: 28 / 22),
                        ),
                      ),
                    ),
                    const SizedBox(height: DsfrSpacings.s1w),
                    Text(
                      PocAssistantTextes.lumoRole,
                      textAlign: TextAlign.center,
                      style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
                    ),
                    const SizedBox(height: DsfrSpacings.s3w),
                    const _Engagements(),
                    const SizedBox(height: DsfrSpacings.s2w),
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const ExcludeSemantics(child: Text('🔐', style: TextStyle(fontSize: 14, height: 1.2))),
                          const SizedBox(width: DsfrSpacings.s1v5),
                          Flexible(
                            child: DsfrLink(
                              label: PocAssistantTextes.lumoInfos,
                              size: DsfrComponentSize.sm,
                              onTap: () => PocAssistantFenetreDonnees.show(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: DsfrSpacings.s1w),
                    Text(
                      PocAssistantTextes.lumoAlbert,
                      textAlign: TextAlign.center,
                      style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(marge, DsfrSpacings.s1w, marge, DsfrSpacings.s2w),
              child: DsfrButton(
                label: PocAssistantTextes.introCestParti,
                variant: DsfrButtonVariant.primary,
                size: DsfrComponentSize.lg,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Le petit trait en haut de la fenêtre : elle se referme aussi d'un geste vers le bas.
class _Poignee extends StatelessWidget {
  const _Poignee();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: DsfrSpacings.s3v, bottom: DsfrSpacings.s1w),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.borderDefaultGrey(context),
              borderRadius: const BorderRadius.all(Radius.circular(2)),
            ),
            child: const SizedBox(width: DsfrSpacings.s5w, height: DsfrSpacings.s1v),
          ),
        ),
      ),
    );
  }
}

/// Les deux engagements de Lumo, dans un même encadré.
class _Engagements extends StatelessWidget {
  const _Engagements();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
        borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s2w)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Engagement(
              emoji: '🤖',
              fond: DsfrColors.blueEcume975,
              titre: PocAssistantTextes.lumoIaTitre,
              texte: PocAssistantTextes.lumoIaTexte,
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: DsfrSpacings.s2w),
              child: DsfrDivider(),
            ),
            _Engagement(
              emoji: '🔒',
              fond: DsfrColors.greenBourgeon975,
              titre: PocAssistantTextes.lumoGardeTitre,
              texte: PocAssistantTextes.lumoGardeTexte,
            ),
          ],
        ),
      ),
    );
  }
}

class _Engagement extends StatelessWidget {
  const _Engagement({required this.emoji, required this.fond, required this.titre, required this.texte});

  final String emoji;
  final Color fond;
  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fond,
              borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s3v)),
            ),
            child: SizedBox.square(
              dimension: DsfrSpacings.s5w,
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20, height: 1.2))),
            ),
          ),
        ),
        const SizedBox(width: DsfrSpacings.s3v),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
              const SizedBox(height: DsfrSpacings.s0v5),
              Text(texte, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
            ],
          ),
        ),
      ],
    );
  }
}
