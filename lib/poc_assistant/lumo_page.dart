import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_conversation.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_reglages_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';

// POC « assistant IA » : l'onglet « Lumo » de la barre du bas, en mode démo (maquettes du 11/12/2026). L'en-tête,
// puis l'assistant : sa présentation à la première ouverture, ensuite la conversation.

class PocLumoPage extends StatelessWidget {
  const PocLumoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      appBar: const PocLumoEnTete(),
      body: const PocAssistantOnglet(),
    );
  }
}

/// L'en-tête de l'onglet : « Lumo », le tag « IA » (le jeune sait toujours qu'il parle à une machine) et, une fois la
/// présentation passée, les réglages de l'assistant.
class PocLumoEnTete extends StatelessWidget implements PreferredSizeWidget {
  const PocLumoEnTete({super.key});

  static const double hauteur = 56;

  @override
  Size get preferredSize => const Size.fromHeight(hauteur);

  @override
  Widget build(BuildContext context) {
    final assistant = PocAssistant.instance;
    return AppBar(
      toolbarHeight: hauteur,
      automaticallyImplyLeading: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      centerTitle: false,
      titleSpacing: DsfrSpacings.s2w,
      // A11y 7.1 / 10.2 : comme sur les autres onglets, le lecteur d'écran commence par le titre. Le tag est lu avec.
      title: AutoFocusA11y(
        child: Semantics(
          headingLevel: 1,
          label: '${PocAssistantTextes.lumo} ${PocAssistantTextes.badgeIa}',
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  PocAssistantTextes.lumo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // H4 mobile de la maquette : 22 / 28.
                  style: DsfrTextStyle.headline4(
                    color: DsfrColorDecisions.textTitleGrey(context),
                  ).copyWith(height: 28 / 22),
                ),
              ),
              const SizedBox(width: DsfrSpacings.s1w),
              DsfrTag(
                label: PocAssistantTextes.badgeIa,
                size: DsfrComponentSize.sm,
                backgroundColor: DsfrColorDecisions.backgroundContrastGrey(context),
                textColor: DsfrColorDecisions.textLabelGrey(context),
              ),
            ],
          ),
        ),
      ),
      actions: [
        ListenableBuilder(
          listenable: assistant,
          builder: (context, _) => assistant.introVue ? pocAssistantBoutonReglages(context) : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
