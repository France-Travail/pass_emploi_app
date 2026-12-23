import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_centre_interet_visuel.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/widgets/emoji_avatar.dart';

class OrientationMetierTile extends StatefulWidget {
  const OrientationMetierTile({
    super.key,
    required this.metier,
    required this.onTap,
    this.trailing,
    this.semanticsKey,
  });

  final OrientationMetierViewModel metier;
  final VoidCallback onTap;
  final Widget? trailing;
  final GlobalKey? semanticsKey;

  @override
  State<OrientationMetierTile> createState() => _OrientationMetierTileState();
}

class _OrientationMetierTileState extends State<OrientationMetierTile> with MaterialStateMixin<OrientationMetierTile> {
  @override
  Widget build(BuildContext context) {
    final metier = widget.metier;
    final trailing = widget.trailing;
    final raison = metier.raisons.firstOrNull;
    final borderRadius = BorderRadius.circular(4);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        borderRadius: borderRadius,
        border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              key: widget.semanticsKey,
              container: true,
              button: true,
              label: [metier.libelle, ?raison].join(', '),
              onTap: widget.onTap,
              excludeSemantics: true,
              child: DsfrFocusWidget(
                isFocused: isFocused,
                borderRadius: borderRadius,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: widget.onTap,
                    borderRadius: borderRadius,
                    focusColor: DsfrColorDecisions.backgroundTransparent(context),
                    onFocusChange: updateMaterialState(WidgetState.focused),
                    child: Padding(
                      padding: const EdgeInsets.all(Margins.spacing_base),
                      child: Row(
                        children: [
                          _Pastille(codeCentreInteret: metier.codeCentreInteretPrincipal),
                          const SizedBox(width: Margins.spacing_base),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  metier.libelle,
                                  style: DsfrTextStyle.bodyLgBold(
                                    color: DsfrColorDecisions.textTitleBlueFrance(context),
                                  ),
                                ),
                                if (raison != null)
                                  Text(
                                    raison,
                                    style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context)),
                                  ),
                              ],
                            ),
                          ),
                          if (trailing == null) ...[
                            const SizedBox(width: Margins.spacing_s),
                            Icon(
                              DsfrIcons.systemArrowRightSLine,
                              color: DsfrColorDecisions.textTitleBlueFrance(context),
                              size: 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille({required this.codeCentreInteret});

  final String? codeCentreInteret;

  @override
  Widget build(BuildContext context) {
    final visuel = OrientationCentreInteretVisuel.of(codeCentreInteret);
    final emoji = visuel.emoji;
    if (emoji != null) return EmojiAvatar(emoji: emoji, color: visuel.fond);
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: visuel.fond, borderRadius: BorderRadius.circular(15)),
      child: Icon(DsfrIcons.mapCompass3Line, size: 24, color: DsfrColorDecisions.artworkMajorBlueFrance(context)),
    );
  }
}
