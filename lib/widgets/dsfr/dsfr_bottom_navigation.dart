import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';

/// Bottom navigation DSFR (navbar mobile).
///
/// Item actif : barre Bleu France en haut (2px), icône + libellé `bodyXsBold`.
/// Item inactif : `textMentionGrey`, `bodyXs`.
class DsfrBottomNavigation extends StatelessWidget {
  const DsfrBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<DsfrBottomNavigationItem> items;

  /// Figma inset top separator: `rgba(118, 123, 168, 0.2)`.
  static const Color _topSeparator = Color(0x33767BA8);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        border: const Border(top: BorderSide(color: _topSeparator)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          // Les libellés longs passent sur deux lignes : les onglets restent alignés en haut.
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _DsfrBottomNavigationTile(
                  item: items[i],
                  selected: i == currentIndex,
                  // A11y 5.1 (audit RAAM du 15/10/2026) : chaque onglet indique qu'il fait partie de la barre
                  // d'onglets et sa position (« Agenda, Onglet 2 sur 5 »), comme la NavigationBar Material.
                  tabLabel: MaterialLocalizations.of(context).tabLabel(tabIndex: i + 1, tabCount: items.length),
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DsfrBottomNavigationItem {
  const DsfrBottomNavigationItem({
    this.icon,
    this.activeIcon,
    this.iconWidget,
    required this.label,
    this.semanticsLabel,
    this.withBadge = false,
    this.tileWrapper,
  }) : assert(
         iconWidget != null || (icon != null && activeIcon != null),
         'Un onglet a ses deux pictogrammes (icon et activeIcon), ou un dessin (iconWidget).',
       );

  final IconData? icon;
  final IconData? activeIcon;

  /// Dessin de 24 × 24 affiché à la place du pictogramme. Il garde ses couleurs, que l'onglet soit actif ou non.
  final Widget? iconWidget;
  final String label;

  /// Nom lu par le lecteur d'écran à la place de [label], quand la pastille porte une information (A11y 1.1).
  final String? semanticsLabel;
  final bool withBadge;
  final Widget Function(Widget child)? tileWrapper;
}

class _DsfrBottomNavigationTile extends StatefulWidget {
  const _DsfrBottomNavigationTile({
    required this.item,
    required this.selected,
    required this.tabLabel,
    required this.onTap,
  });

  final DsfrBottomNavigationItem item;
  final bool selected;
  final String tabLabel;
  final VoidCallback onTap;

  @override
  State<_DsfrBottomNavigationTile> createState() =>
      _DsfrBottomNavigationTileState();
}

class _DsfrBottomNavigationTileState extends State<_DsfrBottomNavigationTile>
    with MaterialStateMixin<_DsfrBottomNavigationTile> {
  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final selected = widget.selected;

    final color = selected
        ? DsfrColorDecisions.textActiveBlueFrance(context)
        : DsfrColorDecisions.textMentionGrey(context);
    final labelStyle = selected
        ? DsfrTextStyle.bodyXsBold(color: color)
        : DsfrTextStyle.bodyXs(color: color);

    Widget icon = SizedBox(
      width: DsfrSpacings.s3w,
      height: DsfrSpacings.s3w,
      child:
          item.iconWidget ??
          Icon(
            selected ? item.activeIcon : item.icon,
            size: DsfrSpacings.s3w,
            color: color,
          ),
    );

    if (item.withBadge) {
      icon = Stack(
        clipBehavior: Clip.none,
        children: [
          icon,
          Positioned(
            top: -1,
            right: -2,
            child: SvgPicture.asset(Drawables.badge),
          ),
        ],
      );
    }

    Widget tile = Semantics(
      selected: selected,
      label: '${item.semanticsLabel ?? item.label}, ${widget.tabLabel}',
      child: InkWell(
        onTap: widget.onTap,
        onFocusChange: updateMaterialState(WidgetState.focused),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return DsfrColorDecisions.backgroundOpenBlueFrance(context);
          }
          return Colors.transparent;
        }),
        child: DsfrFocusWidget(
          isFocused: isFocused,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: selected
                      ? DsfrColorDecisions.borderPlainBlueFrance(context)
                      : Colors.transparent,
                  width: DsfrSpacings.s0v5,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(height: DsfrSpacings.s1v),
                  // A11y 8.2 : le libellé passe à la ligne plutôt que d'être tronqué quand le texte est agrandi.
                  ExcludeSemantics(
                    child: A11yUtils.withTextScale(context)
                        ? _MotsSansCoupure(label: item.label, style: labelStyle)
                        : Text(
                            item.label,
                            style: labelStyle,
                            textAlign: TextAlign.center,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (item.tileWrapper != null) {
      tile = item.tileWrapper!(tile);
    }

    return tile;
  }
}

/// A11y 8.2 : un mot par ligne, à la taille choisie dans les réglages. Le texte n'est plus réduit pour tenir :
/// un mot plus large que l'onglet passe à la ligne plutôt que d'être rétréci.
class _MotsSansCoupure extends StatelessWidget {
  const _MotsSansCoupure({required this.label, required this.style});

  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final mot in label.split(' ')) Text(mot, style: style, textAlign: TextAlign.center),
      ],
    );
  }
}
