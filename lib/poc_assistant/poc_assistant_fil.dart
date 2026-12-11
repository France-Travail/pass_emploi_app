import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_marque.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';
import 'package:pass_emploi_app/widgets/chat/chat_message_container.dart';

// POC « assistant IA » : les éléments du fil. Mêmes bulles que la messagerie avec le conseiller, pour que le jeune
// retrouve ses repères ; la signature « Assistant IA » rappelle à chaque réponse qu'il parle à une machine.

class PocAssistantBulle extends StatelessWidget {
  const PocAssistantBulle({
    super.key,
    required this.texte,
    required this.deMoi,
    this.annonce = false,
    this.avant,
    this.surtitre,
  });

  final String texte;
  final bool deMoi;

  /// A11y : la dernière réponse de l'assistant est annoncée quand elle arrive.
  final bool annonce;

  /// Ce qui précède le texte dans la bulle (les points de « Je cherche… »).
  final Widget? avant;

  /// Essai « Albert » : ce qui situe le message, au-dessus du texte (« Question 2 sur 4 »).
  final String? surtitre;

  @override
  Widget build(BuildContext context) {
    final style = chatBubbleTextStyle(context, isMyMessage: deMoi);
    final surtitre = this.surtitre;
    final contenu = surtitre == null
        ? Text(texte, style: style)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                surtitre,
                style: DsfrTextStyle.bodyXsBold(color: chatBubbleForeground(context, isMyMessage: deMoi)),
              ),
              const SizedBox(height: DsfrSpacings.s0v5),
              Text(texte, style: style),
            ],
          );
    return Align(
      alignment: deMoi ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        // Comme dans la messagerie : une bulle ne prend jamais toute la largeur.
        padding: EdgeInsets.only(left: deMoi ? 77 : 0, right: deMoi ? 0 : 77),
        child: Semantics(
          container: true,
          liveRegion: annonce,
          label: deMoi ? PocAssistantTextes.messageDeMoi : PocAssistantTextes.messageDeLAssistant,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: chatBubbleBackground(context, isMyMessage: deMoi),
              borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s1v)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: DsfrSpacings.s3v),
              child: avant == null
                  ? contenu
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        avant!,
                        const SizedBox(width: DsfrSpacings.s1w),
                        Flexible(child: contenu),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Essai « Albert » : la photo de son CV que le jeune vient d'envoyer, en vignette, du côté de ses messages.
class PocAssistantPhotoBulle extends StatelessWidget {
  const PocAssistantPhotoBulle({super.key, required this.image});

  static const _largeur = 132.0;
  static const _hauteur = 176.0;

  final Uint8List image;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      // A11y : une image, nommée ; ce qui est écrit sur le CV n'est pas lu.
      child: Semantics(
        container: true,
        image: true,
        label: PocAssistantTextes.cvPhotoA11y,
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: chatBubbleBackground(context, isMyMessage: true),
              borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s1v)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s1v),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s0v5)),
                child: ColoredBox(
                  color: DsfrColorDecisions.backgroundDefaultGrey(context),
                  // Le haut du CV, là où on le reconnaît ; l'image est décodée à la taille de la vignette.
                  child: Image.memory(
                    image,
                    width: _largeur,
                    height: _hauteur,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    cacheWidth: (_largeur * 3).round(),
                    gaplessPlayback: true,
                    errorBuilder: (context, _, _) => SizedBox(
                      width: _largeur,
                      height: _hauteur,
                      child: Icon(
                        DsfrIcons.mediaImageLine,
                        size: 32,
                        color: DsfrColorDecisions.textMentionGrey(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sous un message du jeune : l'heure, ou « Non envoyé » quand l'assistant n'a pas répondu.
class PocAssistantLegende extends StatelessWidget {
  const PocAssistantLegende({super.key, required this.heure, this.nonEnvoye = false});

  final String heure;
  final bool nonEnvoye;

  @override
  Widget build(BuildContext context) {
    final couleur = nonEnvoye
        ? DsfrColorDecisions.textDefaultError(context)
        : DsfrColorDecisions.textMentionGrey(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (nonEnvoye) ...[
          ExcludeSemantics(child: Icon(DsfrIcons.systemFrWarningFill, size: 16, color: couleur)),
          const SizedBox(width: DsfrSpacings.s1v5),
        ],
        Text(
          nonEnvoye ? PocAssistantTextes.nonEnvoye : heure,
          style: DsfrTextStyle.bodyXs(color: couleur),
          semanticsLabel: nonEnvoye ? null : heure.toTimeAndDurationForScreenReaders(),
        ),
      ],
    );
  }
}

/// Sous une réponse : « Assistant IA · 10:42 », et deux pouces pour dire si la réponse aide.
class PocAssistantSignature extends StatelessWidget {
  const PocAssistantSignature({
    super.key,
    required this.libelle,
    required this.heure,
    this.avecMarque = true,
    this.avis,
    this.onAvis,
  });

  final String libelle;
  final String heure;
  final bool avecMarque;

  /// vrai = « m'aide », faux = « ne m'aide pas », null = pas d'avis.
  final bool? avis;

  /// null = pas de pouces sous cette réponse.
  final void Function(bool utile)? onAvis;

  @override
  Widget build(BuildContext context) {
    final onAvis = this.onAvis;
    return Row(
      children: [
        if (avecMarque) ...[
          const PocAssistantMarque(taille: 16),
          const SizedBox(width: DsfrSpacings.s1v5),
        ],
        Expanded(
          child: Text(
            '$libelle · $heure',
            style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
            semanticsLabel: '$libelle, ${heure.toTimeAndDurationForScreenReaders()}',
          ),
        ),
        if (onAvis != null) ...[
          _Pouce(
            icone: avis == true ? DsfrIcons.systemThumbUpFill : DsfrIcons.systemThumbUpLine,
            libelle: PocAssistantTextes.pouceOui,
            choisi: avis == true,
            onTap: () => onAvis(true),
          ),
          _Pouce(
            icone: avis == false ? DsfrIcons.systemThumbDownFill : DsfrIcons.systemThumbDownLine,
            libelle: PocAssistantTextes.pouceNon,
            choisi: avis == false,
            onTap: () => onAvis(false),
          ),
        ],
      ],
    );
  }
}

class _Pouce extends StatefulWidget {
  const _Pouce({required this.icone, required this.libelle, required this.choisi, required this.onTap});

  final IconData icone;
  final String libelle;
  final bool choisi;
  final VoidCallback onTap;

  @override
  State<_Pouce> createState() => _PouceState();
}

class _PouceState extends State<_Pouce> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    // A11y : bouton à deux états, dont l'état « choisi » est restitué.
    return Semantics(
      container: true,
      button: true,
      selected: widget.choisi,
      label: widget.libelle,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: widget.libelle,
        child: DsfrFocusWidget(
          isFocused: _focus,
          child: InkWell(
            onTap: widget.onTap,
            focusColor: DsfrColorDecisions.backgroundTransparent(context),
            onFocusChange: (focus) => setState(() => _focus = focus),
            child: SizedBox.square(
              dimension: 44,
              child: Icon(widget.icone, size: 20, color: DsfrColorDecisions.textActionHighBlueFrance(context)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne centrée qui confirme un changement dans le plan, avec « Annuler » quand on peut revenir en arrière.
class PocAssistantLigneSystemeVue extends StatelessWidget {
  const PocAssistantLigneSystemeVue({super.key, required this.ligne, this.onAnnuler});

  final PocAssistantLigneSysteme ligne;
  final VoidCallback? onAnnuler;

  @override
  Widget build(BuildContext context) {
    final onAnnuler = this.onAnnuler;
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: DsfrSpacings.s1v5,
        children: [
          ExcludeSemantics(
            // Essai « Albert » : une ligne d'information ne confirme rien, elle n'a pas la coche verte.
            child: ligne.information
                ? Icon(DsfrIcons.systemInformationLine, size: 16, color: DsfrColorDecisions.textDefaultInfo(context))
                : Icon(DsfrIcons.systemCheckLine, size: 16, color: DsfrColorDecisions.textDefaultSuccess(context)),
          ),
          // A11y : la confirmation est annoncée dès qu'elle s'affiche.
          Semantics(
            liveRegion: true,
            child: Text(ligne.texte, style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textDefaultGrey(context))),
          ),
          if (ligne.actionAnnulable != null && onAnnuler != null)
            DsfrLink(label: PocAssistantTextes.annuler, size: DsfrComponentSize.sm, onTap: onAnnuler),
        ],
      ),
    );
  }
}

/// « Je cherche dans les services… », le temps que la réponse arrive.
class PocAssistantRecherche extends StatefulWidget {
  const PocAssistantRecherche({super.key, this.texte = PocAssistantTextes.recherche});

  /// Essai « Albert » : « Je lis ton CV… », « Je lis ta réponse… ».
  final String texte;

  @override
  State<PocAssistantRecherche> createState() => _PocAssistantRechercheState();
}

class _PocAssistantRechercheState extends State<PocAssistantRecherche> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A11y : pas de clignotement quand le jeune a demandé moins d'animations.
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textMentionGrey(context);
    return PocAssistantBulle(
      texte: widget.texte,
      deMoi: false,
      annonce: true,
      avant: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsfrSpacings.s1v,
            children: [
              for (var point = 0; point < 3; point++)
                Opacity(
                  opacity: _opacite((_animation.value - point / 6) % 1),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
                    child: const SizedBox.square(dimension: 6),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Chaque point s'allume puis s'éteint, l'un après l'autre.
  double _opacite(double phase) {
    if (phase < 0.4) return 0.25 + 0.75 * (phase / 0.4);
    if (phase < 0.8) return 1 - 0.75 * ((phase - 0.4) / 0.4);
    return 0.25;
  }
}

/// Réponses rapides proposées sous le fil : le jeune touche au lieu d'écrire.
class PocAssistantChoixRapides extends StatelessWidget {
  const PocAssistantChoixRapides({super.key, required this.choix, required this.onChoix, this.titre});

  final List<PocAssistantChoix> choix;
  final void Function(PocAssistantChoix choix) onChoix;
  final String? titre;

  @override
  Widget build(BuildContext context) {
    final titre = this.titre;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (titre != null) ...[
          Text(titre, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
          const SizedBox(height: DsfrSpacings.s1w),
        ],
        Wrap(
          spacing: DsfrSpacings.s1w,
          runSpacing: DsfrSpacings.s1w,
          children: [
            for (final proposition in choix)
              DsfrTag(
                label: proposition.libelle,
                size: DsfrComponentSize.md,
                onTap: () => onChoix(proposition),
              ),
          ],
        ),
      ],
    );
  }
}
