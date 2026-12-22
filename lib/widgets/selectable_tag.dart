import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';

/// Étiquette qui se coche et se décoche.
///
/// A11y 5.1 : DsfrTag n'expose qu'un état « sélectionné », sans rôle. L'étiquette est restituée comme une case à
/// cocher, avec son état et son aide. Elle garde son apparence et son focus clavier.
class SelectableTag extends StatelessWidget {
  const SelectableTag({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onSelectionChanged,
    this.semanticsLabel,
    this.hint,
  });

  final String label;
  final bool isSelected;
  final ValueChanged<bool> onSelectionChanged;

  /// Nom lu par le lecteur d'écran, si différent du libellé affiché (A11y 9.6 : y ajouter le titre du groupe).
  final String? semanticsLabel;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (tagContext) => Semantics(
        container: true,
        // A11y 5.1 (iOS) : sans `enabled: true` explicite, VoiceOver annonce l'étiquette « estompé ».
        enabled: true,
        checked: isSelected,
        label: semanticsLabel ?? label,
        hint: hint,
        onTap: () {
          onSelectionChanged(!isSelected);
          // A11y 5.5 : sans cet évènement, TalkBack (avant Android 16) n'annonçait pas le nouvel état.
          A11yUtils.notifyTap(tagContext);
        },
        excludeSemantics: true,
        child: DsfrTag(
          label: label,
          size: DsfrComponentSize.md,
          isSelected: isSelected,
          onSelectionChanged: onSelectionChanged,
        ),
      ),
    );
  }
}
