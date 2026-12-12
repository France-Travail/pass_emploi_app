import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';

// POC « assistant IA » : le badge « IA », et le bouton carré de la zone de saisie. Le visage de Lumo est dans
// lumo_mascotte.dart.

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

/// Bouton carré à icône seule, comme celui de la barre de recherche DSFR : le bouton DSFR du kit garde ses marges de
/// bouton à libellé, trop larges à côté d'un champ. 40 × 40 dans la zone de saisie de Lumo (maquettes du 11/12/2026).
class PocBoutonIcone extends StatefulWidget {
  const PocBoutonIcone({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onPressed,
    this.variante = PocBoutonIconeVariante.primaire,
    this.taille = DsfrSpacings.s5w,
  });

  final IconData icone;

  /// Nom lu par le lecteur d'écran, et infobulle.
  final String libelle;

  /// null = bouton désactivé.
  final VoidCallback? onPressed;
  final PocBoutonIconeVariante variante;
  final double taille;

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
                dimension: widget.taille,
                child: Icon(widget.icone, size: 24, color: couleur),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
