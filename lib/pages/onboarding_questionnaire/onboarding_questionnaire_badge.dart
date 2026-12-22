import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/contrast_badge.dart';

class OnboardingQuestionnaireBadge extends StatelessWidget {
  const OnboardingQuestionnaireBadge.indispensable({super.key, required this.question});
  const OnboardingQuestionnaireBadge.analyse({super.key}) : question = null;

  final String? question;

  @override
  Widget build(BuildContext context) {
    final talkBack = defaultTargetPlatform == TargetPlatform.android && MediaQuery.accessibleNavigationOf(context);
    final analyse = question == null;
    final label = analyse ? Strings.onboardingAnalyse : Strings.onboardingQuestionnaireIndispensable;
    final foreground = analyse
        ? DsfrColorDecisions.textDefaultSuccess(context)
        : DsfrColorDecisionsExtension.textDefaultNew(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        container: true,
        // TalkBack place le focus sur ce premier nœud dès la disparition des boutons.
        // Une région live ou une annonce manuelle lui ferait lire le statut deux fois.
        liveRegion: analyse && !talkBack,
        label: analyse ? label : '$label, $question',
        excludeSemantics: true,
        child: ContrastBadge(
          label: label,
          foregroundColor: foreground,
          backgroundColor: analyse
              ? DsfrColorDecisions.backgroundContrastSuccess(context)
              : DsfrColorDecisionsExtension.backgroundContrastNew(context),
          margin: EdgeInsets.only(top: analyse ? 0 : Margins.spacing_s),
          icon: SvgPicture.asset(
            analyse ? Drawables.questionnaireAnalyse : Drawables.questionnaireIndispensable,
            colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }
}
