import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_fil.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_mascotte.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

// POC « assistant IA » : les éléments du fil, habillés d'après les maquettes Lumo du 11/12/2026. Le jeune écrit dans
// une bulle bleue, à droite ; Lumo répond sans bulle, sur toute la largeur, sous sa signature (voir lumo_fil.dart).

class PocAssistantBulle extends StatelessWidget {
  const PocAssistantBulle({
    super.key,
    required this.texte,
    required this.deMoi,
    this.annonce = false,
    this.surtitre,
    this.titre,
    this.humeur,
  });

  /// Largeur que la bulle du jeune laisse libre à sa gauche (maquette : bulle de 280 au plus sur un écran de 375).
  static const double retraitDuJeune = 63;

  final String texte;
  final bool deMoi;

  /// A11y : la dernière réponse de Lumo est annoncée quand elle arrive.
  final bool annonce;

  /// Essai « Albert » : ce qui situe le message, au-dessus du texte (« Question 2 sur 4 »).
  final String? surtitre;

  /// Lumo : une première ligne en gras (« Salut Paul 👋 »).
  final String? titre;

  /// Lumo : la mascotte à gauche du texte (« j'ai trouvé », « rappel »). « bonjour » se place au-dessus du message :
  /// c'est la page qui le pose.
  final LumoHumeur? humeur;

  @override
  Widget build(BuildContext context) {
    return deMoi ? _duJeune(context) : _deLumo(context);
  }

  Widget _duJeune(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(left: retraitDuJeune),
        child: Semantics(
          container: true,
          label: PocAssistantTextes.messageDeMoi,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColorDecisions.backgroundActionHighBlueFrance(context),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(DsfrSpacings.s2w),
                topRight: Radius.circular(DsfrSpacings.s2w),
                bottomLeft: Radius.circular(DsfrSpacings.s2w),
                bottomRight: Radius.circular(DsfrSpacings.s1v),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w, vertical: DsfrSpacings.s3v),
              child: Text(
                texte,
                style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textInvertedBlueFrance(context)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _deLumo(BuildContext context) {
    final surtitre = this.surtitre;
    final titre = this.titre;
    final humeur = this.humeur;
    final encre = DsfrColorDecisions.textTitleGrey(context);
    // A11y 1.1 : l'emoji d'un titre (« 👋 », « ✅ ») est décoratif.
    final titreVu = titre == null
        ? null
        : Text(
            titre,
            style: DsfrTextStyle.headline6(color: encre),
            semanticsLabel: titre.removeEmojisForScreenReaders(),
          );
    final corps = texte.isEmpty ? null : Text(texte, style: DsfrTextStyle.bodyMd(color: encre));
    // La mascotte se place à gauche de la première ligne : le titre s'il y en a un (maquette O4), sinon le texte
    // (maquette A3).
    Widget avecMascotte(Widget voisin) => humeur == null
        ? voisin
        : Row(
            children: [
              LumoMascotte(humeur: humeur),
              const SizedBox(width: DsfrSpacings.s3v),
              Expanded(child: voisin),
            ],
          );
    return Semantics(
      container: true,
      liveRegion: annonce,
      label: PocAssistantTextes.messageDeLAssistant,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (surtitre != null) ...[
            Text(surtitre, style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textMentionGrey(context))),
            const SizedBox(height: DsfrSpacings.s1v),
          ],
          if (titreVu != null) ...[
            avecMascotte(titreVu),
            if (corps != null) const SizedBox(height: DsfrSpacings.s3v),
            ?corps,
          ] else if (corps != null)
            avecMascotte(corps)
          else if (humeur != null)
            Align(
              alignment: Alignment.centerLeft,
              child: LumoMascotte(humeur: humeur),
            ),
        ],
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
              color: DsfrColorDecisions.backgroundActionHighBlueFrance(context),
              borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s1w)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(DsfrSpacings.s1v),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(DsfrSpacings.s1v)),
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

/// Sous un message du jeune : l'heure, ou « Non envoyé » quand Lumo n'a pas répondu.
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

/// Sous une réponse de Lumo : « Cette réponse t'aide ? », et deux pouces.
class PocAssistantAvis extends StatelessWidget {
  const PocAssistantAvis({super.key, required this.avis, required this.onAvis});

  /// vrai = « m'aide », faux = « ne m'aide pas », null = pas d'avis.
  final bool? avis;
  final void Function(bool utile) onAvis;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // A11y : avec un texte agrandi, la question passe à la ligne au lieu de pousser les pouces hors de l'écran.
        Flexible(
          child: ExcludeSemantics(
            child: Text(
              PocAssistantTextes.avisQuestion,
              style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
            ),
          ),
        ),
        const SizedBox(width: DsfrSpacings.s1v),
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
              child: Icon(widget.icone, size: 24, color: DsfrColorDecisions.textActionHighBlueFrance(context)),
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

/// Lumo cherche (maquette A2) : sa signature, puis la mascotte « je cherche » et ce qu'il fait, le temps que la
/// réponse arrive.
class PocAssistantRecherche extends StatelessWidget {
  const PocAssistantRecherche({super.key, this.texte = PocAssistantTextes.recherche});

  /// « Je cherche dans les services de l'app. », « Je lis ton CV… », « Je lis ta réponse… ».
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsfrSpacings.s1w,
      children: [
        const LumoSignature(),
        PocAssistantBulle(texte: texte, deMoi: false, annonce: true, humeur: LumoHumeur.cherche),
      ],
    );
  }
}

/// Réponses rapides proposées sous le fil : le jeune touche au lieu d'écrire.
class PocAssistantChoixRapides extends StatelessWidget {
  const PocAssistantChoixRapides({super.key, required this.choix, required this.onChoix, this.titre});

  final List<PocAssistantChoix> choix;
  final void Function(PocAssistantChoix choix) onChoix;

  /// « Pour aller plus loin », au-dessus des propositions.
  final String? titre;

  @override
  Widget build(BuildContext context) {
    final titre = this.titre;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (titre != null) ...[
          Text(titre, style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textMentionGrey(context))),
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
