import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/pages/accueil/invite/invite_action_plan_section.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_emoji_illustration.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/group_label_semantics.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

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
          Expanded(child: Text(libelle, style: style.copyWith(height: 24 / 16))),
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

/// Une suggestion proposée sur « C'est prêt » : la première non faite d'un objectif.
class PocPropositionDeDepart {
  const PocPropositionDeDepart(this.objectif, this.action);

  final ActionPlanObjective objectif;
  final ActionPlanAction action;

  /// Une proposition par objectif, dans l'ordre du plan, [maximum] au plus, sans les objectifs de [themesExclus].
  static List<PocPropositionDeDepart> depuis(
    ActionPlan plan, {
    int maximum = 3,
    Set<String> themesExclus = const {},
  }) {
    final propositions = <PocPropositionDeDepart>[];
    for (final objectif in plan.objectives) {
      if (propositions.length == maximum) break;
      if (themesExclus.contains(objectif.theme)) continue;
      final action = objectif.actions.where((action) => !action.done).firstOrNull;
      if (action != null) propositions.add(PocPropositionDeDepart(objectif, action));
    }
    return propositions;
  }
}

/// Écran « C'est prêt » (maquettes U7 invité et A7 accompagné) : le nombre de suggestions par thème, puis le choix
/// de la première. Le bouton mène à l'accueil, sur la suggestion choisie.
///
/// [proposerLeTest] (le jeune ne sait pas encore quel métier, maquette A-Questionnaire du parcours métiers) : « Je
/// trouve des métiers faits pour moi » vient en premier, choisi d'avance, à la place de la suggestion « Des métiers ».
/// Le bouton donne alors [idTest].
class PocSuggestionsPretes extends StatefulWidget {
  const PocSuggestionsPretes({
    super.key,
    required this.plan,
    required this.prenom,
    required this.accompagne,
    required this.onCommencer,
    this.proposerLeTest = false,
  });

  static const idTest = 'poc-parcours-metiers';

  final ActionPlan plan;
  final String? prenom;
  final bool accompagne;
  final void Function(String? actionId) onCommencer;
  final bool proposerLeTest;

  @override
  State<PocSuggestionsPretes> createState() => _PocSuggestionsPretesState();
}

class _PocSuggestionsPretesState extends State<PocSuggestionsPretes> {
  static const _themeMetiers = 'DECOUVRIR_METIERS';

  late final List<PocPropositionDeDepart> _propositions = widget.proposerLeTest
      ? PocPropositionDeDepart.depuis(widget.plan, maximum: 2, themesExclus: const {_themeMetiers})
      : PocPropositionDeDepart.depuis(widget.plan);
  late String? _choix = widget.proposerLeTest ? PocSuggestionsPretes.idTest : _propositions.firstOrNull?.action.id;

  @override
  Widget build(BuildContext context) {
    final objectifs = widget.plan.objectives.where((objectif) => objectif.actions.isNotEmpty).toList();
    final total = objectifs.fold<int>(0, (somme, objectif) => somme + objectif.totalCount);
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
                const SizedBox(height: 12),
                AutoFocusA11y(
                  child: PocTitreSurligne(
                    debut: PocOnboardingTextes.pretTitreDebut(widget.prenom),
                    surligne: PocOnboardingTextes.pretTitreSurligne(total),
                    fontSize: 28,
                    lineHeight: 36,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final objectif in objectifs)
                      _EtiquetteTheme(
                        libelle: PocOnboardingTextes.pretTheme(
                          '${actionPlanEmojiForTheme(objectif.theme)} ${_libelleCourt(objectif)}',
                          objectif.totalCount,
                        ),
                      ),
                  ],
                ),
                if (_propositions.isNotEmpty || widget.proposerLeTest) ...[
                  const SizedBox(height: 20),
                  Semantics(
                    headingLevel: 2,
                    child: Text(
                      PocOnboardingTextes.pretQuestion,
                      style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context))
                          .copyWith(height: 28 / 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (widget.proposerLeTest)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GroupLabelSemantics(
                        groupLabel: PocOnboardingTextes.pretGroupeA11y,
                        child: DsfrRadioRichButton<String>(
                          title: ParcoursMetiersTextes.questionnaireProposition,
                          description: ParcoursMetiersTextes.questionnairePropositionDetail,
                          value: PocSuggestionsPretes.idTest,
                          groupValue: _choix,
                          size: DsfrComponentSize.md,
                          isExpanded: true,
                          trailingIcon: OnboardingQuestionnaireEmojiIllustration(
                            emoji: actionPlanEmojiForTheme(_themeMetiers),
                            backgroundColor: actionPlanColorForTheme(_themeMetiers),
                          ),
                          onChanged: (valeur) => setState(() => _choix = valeur),
                        ),
                      ),
                    ),
                  for (final proposition in _propositions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GroupLabelSemantics(
                        groupLabel: PocOnboardingTextes.pretGroupeA11y,
                        child: DsfrRadioRichButton<String>(
                          title: proposition.action.label,
                          value: proposition.action.id,
                          groupValue: _choix,
                          size: DsfrComponentSize.md,
                          isExpanded: true,
                          trailingIcon: OnboardingQuestionnaireEmojiIllustration(
                            emoji: actionPlanEmojiForTheme(proposition.objectif.theme),
                            backgroundColor: actionPlanColorForTheme(proposition.objectif.theme),
                          ),
                          onChanged: (valeur) => setState(() => _choix = valeur),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                if (widget.accompagne)
                  PocEncart(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          PocOnboardingTextes.pretEncartTitre,
                          semanticsLabel: PocOnboardingTextes.pretEncartTitre.removeEmojisForScreenReaders(),
                          style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                              .copyWith(height: 24 / 16),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          PocOnboardingTextes.pretEncartTexte,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))
                              .copyWith(height: 20 / 14),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    PocOnboardingTextes.pretNoteInvite,
                    style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context))
                        .copyWith(height: 24 / 14),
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

/// Étiquette DSFR non cliquable (fond gris contrasté) : restituée comme un simple texte (A11y 6.2).
class _EtiquetteTheme extends StatelessWidget {
  const _EtiquetteTheme({required this.libelle});

  final String libelle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: libelle.removeEmojisForScreenReaders(),
      excludeSemantics: true,
      child: DsfrTag(
        label: libelle,
        size: DsfrComponentSize.sm,
        backgroundColor: DsfrColorDecisions.backgroundContrastGrey(context),
        textColor: DsfrColorDecisions.textLabelGrey(context),
      ),
    );
  }
}

/// Nom court du thème, comme dans la maquette (« Un emploi · 9 ») ; sinon le titre de l'objectif.
String _libelleCourt(ActionPlanObjective objectif) => switch (objectif.theme) {
  'EMPLOI' => 'Un emploi',
  'DECOUVRIR_METIERS' => 'Des métiers',
  'ORIENTER' => 'M’orienter',
  'FORMER' => 'Me former',
  'STAGE_IMMERSION' => 'Un stage',
  'ALTERNANCE' => 'Une alternance',
  'ENGAGER' => 'M’engager',
  'MOBILITE_INTERNATIONALE' => 'L’international',
  'ACCOMPAGNE' => 'Mes démarches',
  'CREER_ACTIVITE' => 'Mon activité',
  'VIE_QUOTIDIENNE' => 'Mon quotidien',
  'PAS_DE_PERMIS' => 'Mon permis',
  'PAS_DE_TRANSPORT' => 'Mes trajets',
  'PAS_DE_LOGEMENT' => 'Mon logement',
  'MANQUE_CONFIANCE' => 'Ma confiance',
  'FIN_DE_MOIS' => 'Mes fins de mois',
  'PAS_DE_DIPLOME' => 'Un diplôme',
  'PEU_EXPERIENCE' => 'De l’expérience',
  'SANTE' => 'Ma santé',
  'GARDE_ENFANT' => 'Mes enfants',
  'NUMERIQUE' => 'Le numérique',
  'FRANCAIS' => 'Le français',
  _ => objectif.title,
};
