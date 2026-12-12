import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_conversation.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fenetres.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_reglages_page.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';

// POC « assistant IA » : l'onglet « Lumo » de la barre du bas, en mode démo (maquettes du 11/12/2026). L'en-tête,
// puis l'assistant : sa présentation à la première ouverture, dans une fenêtre du bas, et la conversation.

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

/// L'en-tête de l'onglet : « Lumo », le tag « IA » (le jeune sait toujours qu'il parle à une machine) ; à droite,
/// « Nouvelle conversation » dès qu'il y a un échange, puis les réglages de Lumo.
class PocLumoEnTete extends StatelessWidget implements PreferredSizeWidget {
  const PocLumoEnTete({super.key});

  static const double hauteur = 56;

  @override
  Size get preferredSize => const Size.fromHeight(hauteur);

  Future<void> _nouvelleConversation(BuildContext context) async {
    final confirme = await PocAssistantFenetreEffacer.showNouvelleConversation(context);
    if (!confirme) return;
    PocAssistant.instance.effacer();
    // A11y : le fil se vide sans autre signe ; le lecteur d'écran le dit.
    A11yUtils.announce(PocAssistantTextes.effacerFait);
  }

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
          builder: (context, _) => assistant.conversationCommencee
              ? pocLumoBoutonDEnTete(
                  context,
                  libelle: PocAssistantTextes.nouvelleConversation,
                  icone: const LumoIconeNouvelleConversation(),
                  onPressed: () => _nouvelleConversation(context),
                )
              : const SizedBox.shrink(),
        ),
        pocAssistantBoutonReglages(context),
        const SizedBox(width: DsfrSpacings.s1v),
      ],
    );
  }
}

/// Un bouton à icône de l'en-tête de Lumo : zone de 48 px, contour de focus DSFR.
IconButton pocLumoBoutonDEnTete(
  BuildContext context, {
  required String libelle,
  required Widget icone,
  required VoidCallback onPressed,
}) {
  return IconButton(
    onPressed: onPressed,
    tooltip: libelle,
    focusColor: DsfrColorDecisions.backgroundTransparent(context),
    // A11y 2.3 : contour de focus DSFR (le focus est celui du bouton, lu juste au-dessus).
    icon: Builder(
      builder: (context) => DsfrFocusWidget(
        isFocused: Focus.maybeOf(context)?.hasPrimaryFocus ?? false,
        child: Padding(padding: const EdgeInsets.all(DsfrSpacings.s1w), child: icone),
      ),
    ),
  );
}

/// « Nouvelle conversation » : une bulle avec un « + » (maquette). Le jeu d'icônes DSFR n'a pas ce dessin : la bulle
/// et le « + » y sont, on les assemble.
class LumoIconeNouvelleConversation extends StatelessWidget {
  const LumoIconeNouvelleConversation({super.key});

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textActionHighBlueFrance(context);
    return SizedBox.square(
      dimension: DsfrSpacings.s3w,
      child: Stack(
        children: [
          Icon(DsfrIcons.communicationChat3Line, size: DsfrSpacings.s3w, color: couleur),
          // Le « + » est centré dans le corps de la bulle, au-dessus de sa pointe.
          Positioned(left: 7, top: 5.5, child: Icon(DsfrIcons.systemAddLine, size: 10, color: couleur)),
        ],
      ),
    );
  }
}
