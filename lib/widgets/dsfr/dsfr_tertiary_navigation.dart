import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';

/// Navigation tertiaire DSFR — proche du [TabBar] Material.
///
/// Spec : https://www.systeme-de-design.gouv.fr/version-courante/fr/composants/navigation-tertiaire
///
/// Indicateur bas Bleu France, libellé actif Bleu France, séparateur gris.
/// Se synchronise avec un [TabController] (`DefaultTabController` / deep links).
class DsfrTertiaryNavigation extends StatelessWidget {
  const DsfrTertiaryNavigation({
    super.key,
    required this.labels,
    this.controller,
    this.badgeCountByTabIndex = const {},
    this.tagByTabIndex = const {},
    this.compact = false,
  });

  final List<String> labels;
  final TabController? controller;
  final Map<int, int> badgeCountByTabIndex;

  /// Courte étiquette affichée après le libellé d'un onglet (ex. « IA ») et lue avec lui.
  final Map<int, String> tagByTabIndex;

  /// Onglets plus serrés (texte de 14 px), quand trois libellés ne tiennent pas sur la largeur.
  final bool compact;

  double get _labelPadding => compact ? DsfrSpacings.s1w : DsfrSpacings.s2w;

  TextStyle _labelStyle(Color color, {required bool selected}) {
    if (compact) return selected ? DsfrTextStyle.bodySmBold(color: color) : DsfrTextStyle.bodySm(color: color);
    return selected ? DsfrTextStyle.bodyMdBold(color: color) : DsfrTextStyle.bodyMd(color: color);
  }

  @override
  Widget build(BuildContext context) {
    // A11y 8.2 (audit RAAM du 15/10/2026) : quand les onglets ne tiennent plus sur la largeur (texte agrandi), ils
    // passent sur plusieurs lignes au lieu de défiler hors de l'écran.
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth - 2 * DsfrSpacings.s1w;
        if (_tabsWidth(context) <= availableWidth) return _scrollableTabBar(context);
        return _WrappedTabs(
          labels: labels,
          controller: controller ?? DefaultTabController.of(context),
          badgeCountByTabIndex: badgeCountByTabIndex,
          tagByTabIndex: tagByTabIndex,
        );
      },
    );
  }

  double _tabsWidth(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    double textWidth(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textScaler: textScaler,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    var width = 0.0;
    for (var i = 0; i < labels.length; i++) {
      width += textWidth(labels[i], _labelStyle(Colors.black, selected: true)) + 2 * _labelPadding;
      if ((badgeCountByTabIndex[i] ?? 0) > 0) width += DsfrSpacings.s1w + textScaler.scale(DsfrSpacings.s3w);
      final tag = tagByTabIndex[i];
      if (tag != null) {
        width += DsfrSpacings.s1w + textWidth(tag, _TabTag.style(Colors.black)) + 2 * _TabTag.padding;
      }
    }
    return width;
  }

  Widget _scrollableTabBar(BuildContext context) {
    final activeColor = DsfrColorDecisions.textActiveBlueFrance(context);
    final inactiveColor = DsfrColorDecisions.textActionHighGrey(context);
    final dividerColor = DsfrColorDecisions.borderDefaultGrey(context);
    final hoverColor = DsfrColorDecisions.backgroundOpenBlueFrance(context);

    return TabBar(
      controller: controller,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s1w),
      labelPadding: EdgeInsets.symmetric(horizontal: _labelPadding),
      indicatorSize: TabBarIndicatorSize.label,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: activeColor, width: 2),
      ),
      dividerColor: dividerColor,
      dividerHeight: 1,
      labelColor: activeColor,
      unselectedLabelColor: inactiveColor,
      labelStyle: _labelStyle(activeColor, selected: true),
      unselectedLabelStyle: _labelStyle(inactiveColor, selected: false),
      // A11y 2.3 : au focus clavier, contour DSFR autour du libellé (voir _tab) à la place du fond bleu pâle (1,3:1).
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed) || states.contains(WidgetState.hovered)) {
          return hoverColor;
        }
        return Colors.transparent;
      }),
      tabs: [
        for (var i = 0; i < labels.length; i++) _tab(labels[i], badgeCountByTabIndex[i] ?? 0, tagByTabIndex[i]),
      ],
    );
  }

  Tab _tab(String label, int badgeCount, String? tag) {
    final content = _tabContent(label, badgeCount, tag: tag);
    // Le focus clavier est porté par l'InkWell de l'onglet, juste au-dessus : on le lit pour tracer le contour DSFR.
    return Tab(
      child: Builder(
        builder: (context) => DsfrFocusWidget(
          isFocused: Focus.maybeOf(context)?.hasPrimaryFocus ?? false,
          child: content,
        ),
      ),
    );
  }
}

Widget _tabContent(String label, int badgeCount, {TextStyle? style, String? tag}) {
  if (badgeCount <= 0 && tag == null) return Text(label, style: style);
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: Text(label, style: style)),
      if (tag != null) ...[
        const SizedBox(width: DsfrSpacings.s1w),
        _TabTag(tag),
      ],
      if (badgeCount > 0) ...[
        const SizedBox(width: DsfrSpacings.s1w),
        DsfrBadge(
          label: badgeCount > 9 ? '9+' : '$badgeCount',
          type: DsfrBadgeType.news,
          size: DsfrComponentSize.sm,
          backgroundCustomColor: DsfrColors.purpleGlycine950,
          textCustomColor: DsfrColors.purpleGlycineSun319,
        ),
      ],
    ],
  );
}

/// Étiquette grise après le libellé d'un onglet.
class _TabTag extends StatelessWidget {
  const _TabTag(this.label);

  static const double padding = DsfrSpacings.s1v5;

  static TextStyle style(Color color) => DsfrTextStyle.bodyXsBold(color: color);

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundContrastGrey(context),
        borderRadius: BorderRadius.circular(DsfrSpacings.s1v),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: padding),
        child: Text(label, style: style(DsfrColorDecisions.textDefaultGrey(context))),
      ),
    );
  }
}

/// Onglets sur plusieurs lignes, synchronisés avec le [TabController] (même restitution que le TabBar Material :
/// « sélectionné », libellé, « Onglet 2 sur 3 »).
class _WrappedTabs extends StatelessWidget {
  const _WrappedTabs({
    required this.labels,
    required this.controller,
    required this.badgeCountByTabIndex,
    required this.tagByTabIndex,
  });

  final List<String> labels;
  final TabController controller;
  final Map<int, int> badgeCountByTabIndex;
  final Map<int, String> tagByTabIndex;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s1w),
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => Wrap(
            children: [
              for (var i = 0; i < labels.length; i++)
                _WrappedTab(
                  label: labels[i],
                  badgeCount: badgeCountByTabIndex[i] ?? 0,
                  tag: tagByTabIndex[i],
                  selected: controller.index == i,
                  semanticsLabel: MaterialLocalizations.of(context).tabLabel(tabIndex: i + 1, tabCount: labels.length),
                  onTap: () => controller.animateTo(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WrappedTab extends StatefulWidget {
  const _WrappedTab({
    required this.label,
    required this.badgeCount,
    required this.tag,
    required this.selected,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String label;
  final int badgeCount;
  final String? tag;
  final bool selected;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  State<_WrappedTab> createState() => _WrappedTabState();
}

class _WrappedTabState extends State<_WrappedTab> with MaterialStateMixin<_WrappedTab> {
  @override
  Widget build(BuildContext context) {
    final activeColor = DsfrColorDecisions.textActiveBlueFrance(context);
    final style = widget.selected
        ? DsfrTextStyle.bodyMdBold(color: activeColor)
        : DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textActionHighGrey(context));
    return Semantics(
      container: true,
      selected: widget.selected,
      label: '${[widget.label, ?widget.tag].join(' ')}, ${widget.semanticsLabel}',
      onTap: widget.onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: widget.onTap,
        onFocusChange: updateMaterialState(WidgetState.focused),
        focusColor: DsfrColorDecisions.backgroundTransparent(context),
        hoverColor: DsfrColorDecisions.backgroundOpenBlueFrance(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: DsfrSpacings.s6w),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: widget.selected ? activeColor : Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s3v),
                child: DsfrFocusWidget(
                  isFocused: isFocused,
                  child: _tabContent(widget.label, widget.badgeCount, style: style, tag: widget.tag),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
