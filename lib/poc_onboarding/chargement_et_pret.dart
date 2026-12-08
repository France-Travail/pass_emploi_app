import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/onboarding_questionnaire_answers.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_emoji_illustration.dart';
import 'package:pass_emploi_app/poc_onboarding/estimation_suggestions.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/group_label_semantics.dart';

/// Écran de chargement (maquette Q9) : le nombre de suggestions trouvées, la progression et 4 étapes.
/// [nombre] est l'estimation du questionnaire, puis le vrai nombre dès que le plan est arrivé.
class PocChargementSuggestions extends StatelessWidget {
  const PocChargementSuggestions({super.key, required this.nombre, required this.progression});

  final int nombre;
  final double progression;

  static const _etapes = [
    PocOnboardingTextes.chargementEtapeProfil,
    PocOnboardingTextes.chargementEtapeProximite,
    PocOnboardingTextes.chargementEtapeTri,
    PocOnboardingTextes.chargementEtapeAccueil,
  ];

  // Seuils de progression où chaque étape se termine ; la dernière se termine à la fin.
  static const _seuils = [0.25, 0.5, 0.85, 1.0];

  @override
  Widget build(BuildContext context) {
    final progressionBornee = progression.clamp(0.0, 1.0);
    final etapeEnCours = _seuils.indexWhere((seuil) => progressionBornee < seuil);
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            const Positioned(right: -30, top: -30, child: PocDecoImage(PocDeco.formeRosePetite)),
            const Positioned(left: -130, bottom: -86, child: PocDecoImage(PocDeco.formeVerteGrande)),
            SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PocDecoImage(PocDeco.pointsLigne),
                      const SizedBox(height: 16),
                      PocBadge(
                        DsfrBadge(
                          label: PocOnboardingTextes.chargementBadge,
                          type: DsfrBadgeType.custom,
                          backgroundCustomColor: DsfrColors.greenBourgeon925,
                          textCustomColor: DsfrColors.grey50,
                          size: DsfrComponentSize.sm,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // A11y 7.1 : un seul en-tête, « 27 suggestions d'actions trouvées pour toi ».
                      Semantics(
                        headingLevel: 1,
                        liveRegion: true,
                        label: nombre > 0 ? PocOnboardingTextes.chargementA11y(nombre) : null,
                        excludeSemantics: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: nombre.toDouble()),
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOut,
                              builder: (context, valeur, _) => Text(
                                nombre > 0 ? '${valeur.round()}' : '…',
                                style: DsfrTextStyle.displayXl(color: DsfrColors.blueFranceSun113)
                                    .copyWith(fontSize: 96, height: 1),
                              ),
                            ),
                            const SizedBox(height: 16),
                            PocTitreSurligne(
                              debut: PocOnboardingTextes.chargementTitreDebut(nombre),
                              surligne: PocOnboardingTextes.chargementTitreSurligne,
                              fontSize: 30,
                              lineHeight: 38,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        PocOnboardingTextes.chargementTexte,
                        style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textDefaultGrey(context))
                            .copyWith(height: 28 / 18),
                      ),
                      const SizedBox(height: 16),
                      _BarreDeProgression(progression: progressionBornee),
                      const SizedBox(height: 16),
                      for (var i = 0; i < _etapes.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _EtapeDuChargement(
                          libelle: _etapes[i],
                          etat: etapeEnCours == -1 || i < etapeEnCours
                              ? _EtatEtape.terminee
                              : i == etapeEnCours
                              ? _EtatEtape.enCours
                              : _EtatEtape.aVenir,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BarreDeProgression extends StatelessWidget {
  const _BarreDeProgression({required this.progression});

  final double progression;

  @override
  Widget build(BuildContext context) {
    // A11y 8.1 : un seul nœud, « Progression, 52 % ».
    return Semantics(
      container: true,
      label: 'Progression',
      value: '${(progression * 100).round()} %',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: DsfrColors.grey950)),
              FractionallySizedBox(
                widthFactor: progression,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DsfrColors.blueFranceSun113,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _EtatEtape { terminee, enCours, aVenir }

class _EtapeDuChargement extends StatelessWidget {
  const _EtapeDuChargement({required this.libelle, required this.etat});

  final String libelle;
  final _EtatEtape etat;

  @override
  Widget build(BuildContext context) {
    final pastille = switch (etat) {
      _EtatEtape.terminee => Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: DsfrColors.greenBourgeon925, shape: BoxShape.circle),
        child: Icon(DsfrIcons.systemCheckLine, size: 16, color: DsfrColors.grey50),
      ),
      _EtatEtape.enCours => const SizedBox(width: 24, height: 24, child: CustomPaint(painter: _CercleEnTirets())),
      _EtatEtape.aVenir => Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context), width: 2),
        ),
      ),
    };
    final style = switch (etat) {
      _EtatEtape.terminee => DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)),
      _EtatEtape.enCours => DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
      _EtatEtape.aVenir => DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textMentionGrey(context)),
    };
    // A11y 1.2 : l'état de l'étape, donné par la pastille, est lu avec son libellé.
    return Semantics(
      container: true,
      label: switch (etat) {
        _EtatEtape.terminee => PocOnboardingTextes.etapeTermineeA11y(libelle),
        _EtatEtape.enCours => PocOnboardingTextes.etapeEnCoursA11y(libelle),
        _EtatEtape.aVenir => PocOnboardingTextes.etapeAVenirA11y(libelle),
      },
      excludeSemantics: true,
      child: Row(
        children: [
          pastille,
          const SizedBox(width: 10),
          Expanded(
            child: Text(libelle, style: style.copyWith(height: 24 / 16)),
          ),
        ],
      ),
    );
  }
}

/// Pastille de l'étape en cours : cercle bleu France en tirets (maquette : bordure 3 px en tirets).
class _CercleEnTirets extends CustomPainter {
  const _CercleEnTirets();

  @override
  void paint(Canvas canvas, Size size) {
    const epaisseur = 3.0;
    final rayon = (size.shortestSide - epaisseur) / 2;
    final centre = size.center(Offset.zero);
    final pinceau = Paint()
      ..color = DsfrColors.blueFranceSun113
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur
      ..strokeCap = StrokeCap.butt;
    const nombreDeTirets = 8;
    const angleParTiret = 2 * math.pi / nombreDeTirets;
    for (var i = 0; i < nombreDeTirets; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: rayon),
        i * angleParTiret - math.pi / 2,
        angleParTiret * 0.6,
        false,
        pinceau,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Écran « C'est prêt » (maquette U7 du 08/12/2026, 420:2270) : tous les objectifs et freins cochés qui ont des
/// suggestions, dans l'ordre du plan (celui du questionnaire, que l'API applique), avec leur nombre de suggestions. Le
/// premier est choisi d'avance (choix de Steph : plus de simulateur d'aides mis en premier). Le bouton mène à
/// l'accueil, sur l'objectif choisi, ouvert.
class PocSuggestionsPretes extends StatefulWidget {
  const PocSuggestionsPretes({super.key, required this.plan, required this.prenom, required this.onCommencer});

  final ActionPlan plan;
  final String? prenom;
  final void Function(String? objectifId) onCommencer;

  @override
  State<PocSuggestionsPretes> createState() => _PocSuggestionsPretesState();
}

class _PocSuggestionsPretesState extends State<PocSuggestionsPretes> {
  late final List<ActionPlanObjective> _objectifs = [
    for (final objectif in widget.plan.objectives)
      if (objectif.actions.isNotEmpty) objectif,
  ];
  late String? _choix = _objectifs.firstOrNull?.id;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PocBadge(
                  DsfrBadge(
                    label: PocOnboardingTextes.pretBadge,
                    type: DsfrBadgeType.success,
                    size: DsfrComponentSize.sm,
                    withIcon: true,
                  ),
                ),
                const SizedBox(height: 16),
                AutoFocusA11y(
                  child: PocTitreSurligne(
                    debut: PocOnboardingTextes.pretTitreDebut(widget.prenom),
                    surligne: PocOnboardingTextes.pretTitreSurligne,
                    fontSize: 28,
                    lineHeight: 36,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  PocOnboardingTextes.pretTexte(
                    avecObjectifs: _objectifs.any((objectif) => !_estUnFrein(objectif)),
                    avecFreins: _objectifs.any(_estUnFrein),
                  ),
                  style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))
                      .copyWith(height: 24 / 16),
                ),
                const SizedBox(height: 16),
                for (final objectif in _objectifs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GroupLabelSemantics(
                      groupLabel: PocOnboardingTextes.pretGroupeA11y,
                      child: DsfrRadioRichButton<String>(
                        title: _libelle(objectif),
                        description: _estUnFrein(objectif)
                            ? PocOnboardingTextes.pretFrein(objectif.totalCount)
                            : PocOnboardingTextes.pretObjectif(objectif.totalCount),
                        value: objectif.id,
                        groupValue: _choix,
                        size: DsfrComponentSize.md,
                        isExpanded: true,
                        trailingIcon: OnboardingQuestionnaireEmojiIllustration(
                          emoji: actionPlanEmojiForTheme(objectif.theme),
                          backgroundColor: actionPlanColorForTheme(objectif.theme),
                        ),
                        onChanged: (valeur) => setState(() => _choix = valeur),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: DsfrButton(
              label: PocOnboardingTextes.pretCommencer,
              variant: DsfrButtonVariant.primary,
              size: DsfrComponentSize.lg,
              onPressed: () => widget.onCommencer(_choix),
            ),
          ),
        ),
      ],
    );
  }
}

/// Le libellé coché dans le questionnaire (« Découvrir des métiers », « Pas de permis »), retrouvé par le thème ;
/// sinon le titre de l'objectif.
String _libelle(ActionPlanObjective objectif) {
  for (final questionnaire in QuestionnaireObjectif.values) {
    if (questionnaire.pocTheme == objectif.theme) return questionnaire.label;
  }
  for (final questionnaire in QuestionnaireFrein.values) {
    if (questionnaire.pocTheme == objectif.theme) return questionnaire.label;
  }
  return objectif.title;
}

bool _estUnFrein(ActionPlanObjective objectif) {
  return QuestionnaireFrein.values.any((frein) => frein.pocTheme == objectif.theme);
}
