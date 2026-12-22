import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/ui/margins.dart';

/// Badge dont le libellé passe à la ligne à 200 % (DsfrBadge est une Row sans Flexible : il déborde).
///
/// La sémantique et l'alignement sont à la charge de l'appelant : ils varient d'un écran à l'autre.
class ContrastBadge extends StatelessWidget {
  const ContrastBadge({
    super.key,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.icon,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.only(left: Margins.spacing_xs, right: Margins.spacing_s),
  });

  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final Widget? icon;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(color: backgroundColor, borderRadius: BorderRadius.circular(4)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Margins.spacing_xs,
        children: [
          ?icon,
          Flexible(
            child: Text(
              label.toUpperCase(),
              style: DsfrTextStyle.bodySmBold(color: foregroundColor).copyWith(height: 24 / 14),
            ),
          ),
        ],
      ),
    );
  }
}
