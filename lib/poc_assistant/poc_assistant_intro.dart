import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fenetres.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_marque.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

// POC « assistant IA » : la présentation, à la première ouverture. Qui il est (une IA, qui peut se tromper), ce qu'il
// connaît, ce que le conseiller voit, et ce qu'il ne faut pas lui écrire.

/// Rose 1jeune1solution, pour la forme derrière la marque.
const _rose = Color(0xFFF983F1);

class PocAssistantIntro extends StatelessWidget {
  const PocAssistantIntro({super.key, required this.onCestParti, this.titreDePage = false});

  final VoidCallback onCestParti;

  /// Vrai en pleine page : le titre est celui de l'écran. Dans l'onglet « Lumo », c'est celui de son en-tête.
  final bool titreDePage;

  static const _engagements = [
    (DsfrIcons.editorListCheck, PocAssistantTextes.introPlan),
    (DsfrIcons.systemInformationLine, PocAssistantTextes.introErreur),
    (DsfrIcons.systemEyeOffLine, PocAssistantTextes.introConseiller),
    (DsfrIcons.systemLockLine, PocAssistantTextes.introPrudence),
  ];

  @override
  Widget build(BuildContext context) {
    final titre = Semantics(
      headingLevel: titreDePage ? 1 : 2,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: DsfrSpacings.s1w,
        children: [
          Text(
            PocAssistantTextes.introTitre,
            style: DsfrTextStyle.headline2(color: DsfrColorDecisions.textTitleGrey(context)),
          ),
          const PocAssistantBadgeIa(),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s1w, DsfrSpacings.s2w, DsfrSpacings.s2w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Illustration(),
                const SizedBox(height: DsfrSpacings.s2w),
                // A11y 10.2 : en pleine page, le lecteur d'écran commence par le titre.
                titreDePage ? AutoFocusA11y(child: titre) : titre,
                const SizedBox(height: DsfrSpacings.s1w),
                Text(
                  PocAssistantTextes.introChapo,
                  style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textDefaultGrey(context)),
                ),
                const SizedBox(height: DsfrSpacings.s3w),
                for (final (icone, texte) in _engagements) ...[
                  _Engagement(icone: icone, texte: texte),
                  const SizedBox(height: DsfrSpacings.s2w),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s1w, DsfrSpacings.s2w, DsfrSpacings.s2w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DsfrButton(
                label: PocAssistantTextes.introCestParti,
                variant: DsfrButtonVariant.primary,
                size: DsfrComponentSize.lg,
                onPressed: onCestParti,
              ),
              const SizedBox(height: DsfrSpacings.s1w),
              DsfrButton(
                label: PocAssistantTextes.donneesTitre,
                variant: DsfrButtonVariant.tertiaryWithoutBorder,
                size: DsfrComponentSize.md,
                onPressed: () => PocAssistantFenetreDonnees.show(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Engagement extends StatelessWidget {
  const _Engagement({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.backgroundAltBlueFrance(context),
              borderRadius: BorderRadius.circular(DsfrSpacings.s3v),
            ),
            child: SizedBox.square(
              dimension: DsfrSpacings.s5w,
              child: Icon(icone, size: 24, color: DsfrColorDecisions.textActionHighBlueFrance(context)),
            ),
          ),
        ),
        const SizedBox(width: DsfrSpacings.s3v),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: DsfrSpacings.s1w),
            child: Text(texte, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))),
          ),
        ),
      ],
    );
  }
}

/// La marque de l'assistant devant une forme rose et un semis de points, aux couleurs de 1jeune1solution.
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 132,
        height: 88,
        child: Stack(
          children: [
            const Positioned(
              left: 50,
              top: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _rose,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.elliptical(38, 34),
                    topRight: Radius.elliptical(28, 32),
                    bottomRight: Radius.elliptical(36, 34),
                    bottomLeft: Radius.elliptical(30, 32),
                  ),
                ),
                child: SizedBox.square(dimension: 66),
              ),
            ),
            Positioned(
              left: 88,
              top: 46,
              child: CustomPaint(
                size: const Size(44, 42),
                painter: _Semis(DsfrColorDecisions.textActionHighBlueFrance(context)),
              ),
            ),
            const Positioned(left: 0, top: 12, child: PocAssistantMarque(taille: 72)),
          ],
        ),
      ),
    );
  }
}

class _Semis extends CustomPainter {
  const _Semis(this.couleur);

  static const _pas = 14.0;

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final peinture = Paint()..color = couleur;
    for (var x = _pas / 2; x < size.width; x += _pas) {
      for (var y = _pas / 2; y < size.height; y += _pas) {
        canvas.drawCircle(Offset(x, y), 2, peinture);
      }
    }
  }

  @override
  bool shouldRepaint(_Semis oldDelegate) => oldDelegate.couleur != couleur;
}

/// La présentation en pleine page, depuis l'accueil ou les réglages. Rend vrai quand le jeune touche « C'est parti ».
class PocAssistantIntroPage extends StatelessWidget {
  const PocAssistantIntroPage({super.key});

  static MaterialPageRoute<bool> route() {
    return MaterialPageRoute<bool>(
      settings: const RouteSettings(name: 'assistant-ia/presentation'),
      builder: (context) => const PocAssistantIntroPage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      appBar: const BackAppBar(),
      body: SafeArea(
        child: PocAssistantIntro(titreDePage: true, onCestParti: () => Navigator.of(context).pop(true)),
      ),
    );
  }
}
