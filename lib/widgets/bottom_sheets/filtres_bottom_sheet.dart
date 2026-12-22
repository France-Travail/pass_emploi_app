import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/scroll_to_top_on_a11y_focus.dart';

class FiltresBottomSheet extends StatelessWidget {
  const FiltresBottomSheet({
    super.key,
    required this.title,
    required this.body,
    this.maxHeightFactor = 0.9,
  });

  final String title;
  final Widget body;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * maxHeightFactor,
      ),
      child: Material(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(DsfrSpacings.s2w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: DsfrButton(
                    label: Strings.close,
                    icon: DsfrIcons.systemCloseLine,
                    iconLocation: DsfrButtonIconLocation.right,
                    variant: DsfrButtonVariant.tertiaryWithoutBorder,
                    size: DsfrComponentSize.sm,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(height: DsfrSpacings.s1w),
                Semantics(
                  headingLevel: 1,
                  // A11y 10.2 : revenu sur le titre (TalkBack reboucle après le dernier élément), les filtres repartent
                  // du haut.
                  onDidGainAccessibilityFocus: () => scrollScreenToTopForA11y(context),
                  child: Text(
                    title,
                    style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context)),
                  ),
                ),
                const SizedBox(height: DsfrSpacings.s2w),
                Flexible(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
