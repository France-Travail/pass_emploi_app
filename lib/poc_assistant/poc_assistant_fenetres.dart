import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_bottom_sheet.dart';

// POC « assistant IA » : les fenêtres du bas de l'assistant.

// A11y 7.1 / 10.2 : le titre d'une fenêtre est un en-tête et reçoit le focus du lecteur d'écran à l'ouverture.
class _Titre extends StatelessWidget {
  const _Titre(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return AutoFocusA11y(
      child: Semantics(
        headingLevel: 1,
        child: Text(texte, style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context))),
      ),
    );
  }
}

enum PocAssistantReponseFait { oui, pasEncore, pasPourMoi }

/// « Tu as pu le faire ? », au retour d'un site ou d'un écran ouvert depuis une carte. Rien n'est enregistré sans
/// la réponse du jeune : « Oui, c'est fait » ouvre la fenêtre de déclaration de l'app.
class PocAssistantFenetreFait extends StatelessWidget {
  const PocAssistantFenetreFait({super.key, required this.action});

  final ActionPlanAction action;

  /// null = fenêtre refermée sans réponse.
  static Future<PocAssistantReponseFait?> show(BuildContext context, ActionPlanAction action) {
    return showDsfrBottomSheet<PocAssistantReponseFait>(
      context: context,
      name: 'assistant-ia/tu-as-pu-le-faire',
      builder: (context) => PocAssistantFenetreFait(action: action),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = action.serviceName;
    return DsfrBottomSheet(
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsfrButton(
            label: PocAssistantTextes.faitOui,
            icon: DsfrIcons.systemCheckLine,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(PocAssistantReponseFait.oui),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          DsfrButton(
            label: PocAssistantTextes.faitPasEncore,
            variant: DsfrButtonVariant.secondary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(PocAssistantReponseFait.pasEncore),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          DsfrButton(
            label: PocAssistantTextes.faitPasPourMoi,
            variant: DsfrButtonVariant.tertiaryWithoutBorder,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(PocAssistantReponseFait.pasPourMoi),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Titre(PocAssistantTextes.faitTitre),
          const SizedBox(height: DsfrSpacings.s3v),
          DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.backgroundAltGrey(context),
              borderRadius: BorderRadius.circular(DsfrSpacings.s1v),
            ),
            child: Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s3v),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(action.label, style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))),
                  if (service != null)
                    Text(service, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
                ],
              ),
            ),
          ),
          const SizedBox(height: DsfrSpacings.s3v),
          Text(
            PocAssistantTextes.faitExplication,
            style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
          ),
        ],
      ),
    );
  }
}

/// « Comment mes données sont utilisées » : les engagements de la présentation, en attendant la page définitive.
class PocAssistantFenetreDonnees extends StatelessWidget {
  const PocAssistantFenetreDonnees({super.key});

  static Future<void> show(BuildContext context) {
    return showDsfrBottomSheet<void>(
      context: context,
      name: 'assistant-ia/donnees',
      builder: (context) => const PocAssistantFenetreDonnees(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texte = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    return DsfrBottomSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Titre(PocAssistantTextes.donneesTitre),
          const SizedBox(height: DsfrSpacings.s2w),
          Text(PocAssistantTextes.donneesMessages, style: texte),
          const SizedBox(height: DsfrSpacings.s3v),
          Text(PocAssistantTextes.introConseiller, style: texte),
          const SizedBox(height: DsfrSpacings.s3v),
          Text(PocAssistantTextes.introPrudence, style: texte),
          const SizedBox(height: DsfrSpacings.s3v),
          Text(PocAssistantTextes.donneesEffacer, style: texte),
          const SizedBox(height: DsfrSpacings.s2w),
          Text(
            PocAssistantTextes.donneesProvisoire,
            style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
          ),
        ],
      ),
    );
  }
}

/// Essai « Albert » : avant de choisir une photo de son CV, le jeune lit où elle part et ce qui en est fait. Rien ne
/// quitte le téléphone tant qu'il n'a pas choisi de photo.
class PocAssistantFenetreCv extends StatelessWidget {
  const PocAssistantFenetreCv({super.key});

  /// Vrai si le jeune veut choisir une photo.
  static Future<bool> show(BuildContext context) async {
    final accord = await showDsfrBottomSheet<bool>(
      context: context,
      name: 'assistant-ia/avis-cv',
      builder: (context) => const PocAssistantFenetreCv(),
    );
    return accord == true;
  }

  @override
  Widget build(BuildContext context) {
    final texte = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context));
    return DsfrBottomSheet(
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsfrButton(
            label: PocAssistantTextes.cvFenetreChoisir,
            icon: DsfrIcons.mediaImageLine,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          DsfrButton(
            label: Strings.cancelLabel,
            variant: DsfrButtonVariant.secondary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Titre(PocAssistantTextes.cvFenetreTitre),
          const SizedBox(height: DsfrSpacings.s2w),
          Text(PocAssistantTextes.cvFenetreTexte, style: texte),
          const SizedBox(height: DsfrSpacings.s3v),
          Text(PocAssistantTextes.cvFenetreEssai, style: texte),
          const SizedBox(height: DsfrSpacings.s3v),
          Text(PocAssistantTextes.cvFenetrePdf, style: texte),
          const SizedBox(height: DsfrSpacings.s3v),
          Text(
            PocAssistantTextes.cvFenetrePrudence,
            style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textDefaultGrey(context)),
          ),
        ],
      ),
    );
  }
}

/// Confirmation avant d'effacer la conversation : ce qui disparaît, et ce qui ne change pas. Depuis les réglages
/// (« Effacer ma conversation ») ou depuis l'en-tête de Lumo (« Nouvelle conversation »).
class PocAssistantFenetreEffacer extends StatelessWidget {
  const PocAssistantFenetreEffacer({
    super.key,
    this.titre = PocAssistantTextes.effacerTitre,
    this.texte = PocAssistantTextes.effacerTexte,
    this.confirmer = PocAssistantTextes.effacerConfirmer,
  });

  final String titre;
  final String texte;
  final String confirmer;

  /// Vrai si le jeune confirme.
  static Future<bool> show(BuildContext context) async {
    final confirme = await showDsfrBottomSheet<bool>(
      context: context,
      name: 'assistant-ia/effacer',
      builder: (context) => const PocAssistantFenetreEffacer(),
    );
    return confirme == true;
  }

  /// Lumo, « Nouvelle conversation » : vrai si le jeune confirme.
  static Future<bool> showNouvelleConversation(BuildContext context) async {
    final confirme = await showDsfrBottomSheet<bool>(
      context: context,
      name: 'assistant-ia/nouvelle-conversation',
      builder: (context) => const PocAssistantFenetreEffacer(
        titre: PocAssistantTextes.nouvelleConversationTitre,
        texte: PocAssistantTextes.nouvelleConversationTexte,
        confirmer: PocAssistantTextes.nouvelleConversationConfirmer,
      ),
    );
    return confirme == true;
  }

  @override
  Widget build(BuildContext context) {
    return DsfrBottomSheet(
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsfrButton(
            label: confirmer,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          DsfrButton(
            label: Strings.cancelLabel,
            variant: DsfrButtonVariant.secondary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Titre(titre),
          const SizedBox(height: DsfrSpacings.s2w),
          Text(texte, style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))),
        ],
      ),
    );
  }
}
