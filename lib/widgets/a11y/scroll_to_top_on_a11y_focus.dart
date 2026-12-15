import 'package:flutter/widgets.dart';

/// A11y 10.2 (audit RAAM du 15/10/2026) : ramène en haut le contenu de l'écran qui défile verticalement.
///
/// Après le dernier élément de l'écran, TalkBack reboucle sur le premier (barre de titre, bouton « Retour »).
/// Le contenu qui défile gardait sa position : en avançant, la lecture reprenait au premier élément visible, au
/// milieu du contenu, et tout ce qui le précédait était sauté. TalkBack ne fait défiler une liste que lorsque le
/// focus en sort par un bord, jamais quand il y entre. Appelée quand un élément placé avant le contenu (titre,
/// « Retour », « Fermer ») reçoit le focus du lecteur d'écran, cette fonction remet donc le contenu en haut.
///
/// Concerne toutes les zones qui défilent verticalement de la page (route) qui contient [context], sauf le
/// défilement interne des champs de saisie et les sélecteurs à roue (le faire défiler changerait la valeur choisie).
/// Sans lecteur d'écran, rien ne change : seul le focus d'accessibilité déclenche le retour en haut.
void scrollScreenToTopForA11y(BuildContext context) {
  if (!context.mounted) return;
  final root = ModalRoute.of(context)?.subtreeContext;
  if (root == null) {
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable != null) _scrollToTop(scrollable.position);
    return;
  }

  void visit(Element element) {
    final widget = element.widget;
    if (widget is EditableText || widget is ListWheelScrollView) return;
    if (element is StatefulElement && element.state is ScrollableState) {
      _scrollToTop((element.state as ScrollableState).position);
    }
    element.visitChildren(visit);
  }

  (root as Element).visitChildren(visit);
}

void _scrollToTop(ScrollPosition position) {
  if (position.axis != Axis.vertical || position is PageMetrics || position is FixedExtentMetrics) return;
  if (!position.hasContentDimensions || !position.hasPixels) return;
  if (position.pixels > position.minScrollExtent) position.jumpTo(position.minScrollExtent);
}

/// Ramène en haut le contenu de l'écran quand [child] reçoit le focus du lecteur d'écran
/// (voir [scrollScreenToTopForA11y]).
///
/// À placer autour d'un élément qui précède le contenu qui défile et qui forme un seul nœud pour le lecteur d'écran
/// (bouton « Retour » ou « Fermer » d'une barre de titre) : [child] est fusionné en un nœud, qui reçoit le focus.
/// Pour un élément qui a déjà son propre `Semantics` (titre), passer plutôt
/// `onDidGainAccessibilityFocus: () => scrollScreenToTopForA11y(context)` à ce `Semantics`.
class ScrollToTopOnA11yFocus extends StatelessWidget {
  const ScrollToTopOnA11yFocus({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        onDidGainAccessibilityFocus: () => scrollScreenToTopForA11y(context),
        child: child,
      ),
    );
  }
}
