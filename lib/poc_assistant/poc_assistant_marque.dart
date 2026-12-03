import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';

// POC « assistant IA » : ce qui signe l'assistant partout dans l'app. Une marque (carré violet 1jeune1solution, sans
// prénom ni visage) et le badge « IA ».

/// La marque de l'assistant. [pastille] ajoute le point rouge d'un rappel en attente, cerclé de [fondPastille].
class PocAssistantMarque extends StatelessWidget {
  const PocAssistantMarque({super.key, this.taille = 40, this.pastille = false, this.fondPastille});

  final double taille;
  final bool pastille;
  final Color? fondPastille;

  @override
  Widget build(BuildContext context) {
    // A11y : décorative, l'assistant est toujours nommé par le texte voisin.
    final marque = ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColors.blueFranceMain525,
          borderRadius: BorderRadius.circular(taille * 0.31),
        ),
        child: SizedBox.square(
          dimension: taille,
          child: Icon(DsfrIcons.weatherSparkling2Fill, size: taille * 0.62, color: const Color(0xFFFFFFFF)),
        ),
      ),
    );
    if (!pastille) return marque;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        marque,
        Positioned(
          top: -3,
          right: -3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColors.redMarianneMain472,
              shape: BoxShape.circle,
              border: Border.all(
                color: fondPastille ?? DsfrColorDecisions.backgroundContrastGrey(context),
                width: 2,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            ),
            child: const SizedBox.square(dimension: 10),
          ),
        ),
      ],
    );
  }
}

/// Le badge « IA », à côté du nom de l'assistant : le jeune sait toujours qu'il parle à une machine.
class PocAssistantBadgeIa extends StatelessWidget {
  const PocAssistantBadgeIa({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundContrastGrey(context),
        borderRadius: BorderRadius.circular(DsfrSpacings.s1v),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s1v5),
        child: Text(
          PocAssistantTextes.badgeIa,
          style: DsfrTextStyle.bodyXsBold(color: DsfrColorDecisions.textDefaultGrey(context)),
        ),
      ),
    );
  }
}

enum PocBoutonIconeVariante { primaire, secondaire }

/// Bouton carré à icône seule (48 × 48), comme celui de la barre de recherche DSFR : le bouton DSFR du kit garde ses
/// marges de bouton à libellé, trop larges pour deux boutons à côté d'un champ.
class PocBoutonIcone extends StatefulWidget {
  const PocBoutonIcone({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onPressed,
    this.variante = PocBoutonIconeVariante.primaire,
  });

  final IconData icone;

  /// Nom lu par le lecteur d'écran, et infobulle.
  final String libelle;

  /// null = bouton désactivé.
  final VoidCallback? onPressed;
  final PocBoutonIconeVariante variante;

  @override
  State<PocBoutonIcone> createState() => _PocBoutonIconeState();
}

class _PocBoutonIconeState extends State<PocBoutonIcone> {
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final actif = widget.onPressed != null;
    final primaire = widget.variante == PocBoutonIconeVariante.primaire;
    final fond = !actif
        ? DsfrColorDecisions.backgroundDisabledGrey(context)
        : primaire
        ? DsfrColorDecisions.backgroundActionHighBlueFrance(context)
        : DsfrColorDecisions.backgroundDefaultGrey(context);
    final couleur = !actif
        ? DsfrColorDecisions.textDisabledGrey(context)
        : primaire
        ? DsfrColorDecisions.textInvertedBlueFrance(context)
        : DsfrColorDecisions.textActionHighBlueFrance(context);
    // A11y : un seul nœud bouton, nommé une fois.
    return Semantics(
      container: true,
      button: true,
      enabled: actif,
      label: widget.libelle,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: Tooltip(
        message: widget.libelle,
        child: DsfrFocusWidget(
          isFocused: _focus,
          child: Material(
            color: fond,
            shape: actif && !primaire
                ? Border.all(color: DsfrColorDecisions.borderActionHighBlueFrance(context))
                : null,
            child: InkWell(
              onTap: widget.onPressed,
              canRequestFocus: actif,
              focusColor: DsfrColorDecisions.backgroundTransparent(context),
              onFocusChange: (focus) => setState(() => _focus = focus),
              child: SizedBox.square(
                dimension: DsfrSpacings.s6w,
                child: Icon(widget.icone, size: 24, color: couleur),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
