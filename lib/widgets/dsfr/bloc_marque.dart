import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/scroll_to_top_on_a11y_focus.dart';

class BlocMarque extends StatelessWidget {
  const BlocMarque({super.key, this.height = 70});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: Strings.republiqueFrancaise,
      // A11y 10.2 : placé au-dessus du contenu qui défile, le bloc marque est le premier élément de l'écran, sur
      // lequel TalkBack reboucle après le dernier : le contenu repart alors du haut.
      onDidGainAccessibilityFocus: () => scrollScreenToTopForA11y(context),
      excludeSemantics: true,
      child: SvgPicture.asset(
        isDark ? Drawables.blocMarqueDark : Drawables.blocMarqueLight,
        height: height,
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
      ),
    );
  }
}
