import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';

/// Écran d'avant le questionnaire (maquettes P1 invité et P1b accompagné) : ce que le jeune va faire et obtenir.
/// Passage obligé pour le jeune accompagné (choix du 02/12/2026) : pas de « Plus tard ».
class PocPromesseQuestionnaire extends StatelessWidget {
  const PocPromesseQuestionnaire({
    super.key,
    required this.prenom,
    required this.nombreDeQuestions,
    required this.accompagne,
    required this.onCommencer,
    required this.onRetour,
  });

  final String? prenom;
  final int nombreDeQuestions;
  final bool accompagne;
  final VoidCallback onCommencer;
  final VoidCallback onRetour;

  @override
  Widget build(BuildContext context) {
    final hautDeLEcran = MediaQuery.paddingOf(context).top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const PocFormeHautDroite(PocDeco.formeVerteGrande),
                Padding(
                  padding: EdgeInsets.fromLTRB(24, hautDeLEcran + 8, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DsfrLink(
                        label: Strings.onboardingQuestionnaireBack,
                        icon: DsfrIcons.systemArrowLeftSLine,
                        onTap: onRetour,
                      ),
                      const SizedBox(height: 16),
                      AutoFocusA11y(
                        child: PocTitreSurligne(
                          debut: PocOnboardingTextes.promesseDebut(prenom),
                          surligne: PocOnboardingTextes.promesseSurligne,
                          fontSize: 30,
                          lineHeight: 38,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _Pastille(PocOnboardingTextes.promesseQuestions(nombreDeQuestions), angleDegres: 2),
                          const _Pastille(PocOnboardingTextes.promesseDuree, angleDegres: -2),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _Etapes(accompagne: accompagne),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          PocOnboardingTextes.promessePasser,
                          textAlign: TextAlign.center,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context))
                              .copyWith(height: 24 / 14),
                        ),
                      ),
                      // Points et forme rose de la maquette, sous le texte (jamais derrière).
                      const SizedBox(
                        height: 90,
                        width: double.infinity,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(left: 4, top: 56, child: PocDecoImage(PocDeco.points)),
                            Positioned(right: -94, top: 8, child: PocDecoImage(PocDeco.formeRosePetite)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: DsfrButton(
              label: PocOnboardingTextes.promesseCommencer,
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.lg,
              icon: DsfrIcons.systemArrowRightLine,
              iconLocation: DsfrButtonIconLocation.right,
              onPressed: onCommencer,
            ),
          ),
        ),
      ],
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(this.texte, {required this.angleDegres});

  final String texte;
  final double angleDegres;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleDegres * math.pi / 180,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
          border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [PocOmbre.carte],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(
            texte,
            style: DsfrTextStyle.bodySmBold(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 14),
          ),
        ),
      ),
    );
  }
}

/// « Comment ça marche » en 3 étapes numérotées, reliées par un trait (maquette « Comment ça marche (3 étapes) »).
class _Etapes extends StatelessWidget {
  const _Etapes({required this.accompagne});

  final bool accompagne;

  @override
  Widget build(BuildContext context) {
    final etapes = [
      (PocOnboardingTextes.promesseEtape1Titre, PocOnboardingTextes.promesseEtape1Texte, DsfrColors.greenBourgeon925),
      (PocOnboardingTextes.promesseEtape2Titre, PocOnboardingTextes.promesseEtape2Texte, DsfrColors.purpleGlycine850),
      (
        PocOnboardingTextes.promesseEtape3Titre,
        accompagne ? PocOnboardingTextes.promesseEtape3TexteAccompagne : PocOnboardingTextes.promesseEtape3TexteInvite,
        DsfrColors.greenBourgeon925,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      // A11y : une liste de 3 étapes, chacune lue d'un bloc.
      child: Column(
        children: [
          for (var i = 0; i < etapes.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(
                    child: Column(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: etapes[i].$3, shape: BoxShape.circle),
                          child: Text(
                            '${i + 1}',
                            style: DsfrTextStyle.bodyMdBold(color: DsfrColors.grey50).copyWith(height: 24 / 16),
                          ),
                        ),
                        if (i < etapes.length - 1)
                          Expanded(child: Container(width: 2, color: const Color(0x33161616))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MergeSemantics(
                      child: Padding(
                        padding: EdgeInsets.only(top: 3, bottom: i < etapes.length - 1 ? 16 : 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              etapes[i].$1,
                              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                                  .copyWith(height: 24 / 16),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              etapes[i].$2,
                              style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                                  .copyWith(height: 24 / 14),
                            ),
                          ],
                        ),
                      ),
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
