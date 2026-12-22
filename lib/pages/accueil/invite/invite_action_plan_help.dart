import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/presentation/accueil/invite_accueil_view_model.dart';
import 'package:pass_emploi_app/ui/strings.dart';

class InviteActionPlanHelp extends StatelessWidget {
  const InviteActionPlanHelp({required this.help});

  final InvitePlanHelp help;

  @override
  Widget build(BuildContext context) {
    final blue = DsfrColorDecisions.textActionHighBlueFrance(context);
    final style = DsfrTextStyle.bodySm(
      color: DsfrColorDecisions.textTitleGrey(context),
    ).copyWith(height: 20 / 14);
    final items = [
      ('✅', Strings.inviteAccueilPlanHelpCheck),
      if (help == InvitePlanHelp.autonome)
        ('📈', Strings.inviteAccueilPlanHelpProgress)
      else ...[
        ('📅', Strings.inviteAccueilPlanHelpAgenda),
        ('👩🏽‍💼', Strings.inviteAccueilPlanHelpConseiller),
      ],
      ('🗑️', Strings.inviteAccueilPlanHelpDelete),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundContrastInfo(context),
        borderRadius: BorderRadius.circular(4),
        border: Border(left: BorderSide(color: blue, width: 4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Semantics(
            container: true,
            headingLevel: 3,
            child: Text(
              Strings.inviteAccueilPlanHelpTitle,
              style: DsfrTextStyle.bodyMdBold(color: blue).copyWith(height: 1.5),
            ),
          ),
          Semantics(
            container: true,
            explicitChildNodes: true,
            role: SemanticsRole.list,
            child: Column(
              spacing: 10,
              children: [
                for (final (emoji, label) in items)
                  Semantics(
                    container: true,
                    role: SemanticsRole.listItem,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsfrSpacings.s1w,
                      children: [
                        ExcludeSemantics(
                          child: Text(emoji, style: TextStyle(fontSize: style.fontSize, height: style.height)),
                        ),
                        Expanded(child: Text(label, style: style)),
                      ],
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
