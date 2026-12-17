import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';

/// DsfrBadge ne permet pas le retour à la ligne du libellé à 200 %.
class OnboardingQuestionnaireBadge extends StatefulWidget {
  const OnboardingQuestionnaireBadge.indispensable({super.key, required this.question});
  const OnboardingQuestionnaireBadge.analyse({super.key}) : question = null;

  final String? question;

  @override
  State<OnboardingQuestionnaireBadge> createState() => _OnboardingQuestionnaireBadgeState();
}

class _OnboardingQuestionnaireBadgeState extends State<OnboardingQuestionnaireBadge> {
  Timer? _fallback;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // TalkBack lit déjà le statut en y plaçant le focus à la disparition des boutons. Une région
    // live le ferait lire deux fois. L'annonce de secours ne sert que si le focus n'arrive pas.
    if (widget.question == null &&
        defaultTargetPlatform == TargetPlatform.android &&
        MediaQuery.accessibleNavigationOf(context)) {
      _fallback ??= Timer(AnimationDurations.slow, () {
        if (ModalRoute.isCurrentOf(context) == true) {
          SemanticsService.sendAnnouncement(View.of(context), Strings.onboardingAnalyse, Directionality.of(context));
        }
      });
    }
  }

  @override
  void dispose() {
    _fallback?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final analyse = question == null;
    final label = analyse ? Strings.onboardingAnalyse : Strings.onboardingQuestionnaireIndispensable;
    final foreground = analyse
        ? DsfrColorDecisions.textDefaultSuccess(context)
        : DsfrColorDecisionsExtension.textDefaultNew(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        container: true,
        liveRegion: analyse && _fallback == null,
        onDidGainAccessibilityFocus: _fallback?.cancel,
        label: analyse ? label : '$label, $question',
        excludeSemantics: true,
        child: Container(
          margin: EdgeInsets.only(top: analyse ? 0 : Margins.spacing_s),
          padding: const EdgeInsets.only(left: Margins.spacing_xs, right: Margins.spacing_s),
          decoration: BoxDecoration(
            color: analyse
                ? DsfrColorDecisions.backgroundContrastSuccess(context)
                : DsfrColorDecisionsExtension.backgroundContrastNew(context),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Margins.spacing_xs,
            children: [
              SvgPicture.asset(
                analyse ? Drawables.questionnaireAnalyse : Drawables.questionnaireIndispensable,
                colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
              ),
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  style: DsfrTextStyle.bodySmBold(color: foreground).copyWith(height: 24 / 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
