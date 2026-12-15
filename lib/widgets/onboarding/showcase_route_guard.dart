import 'package:flutter/widgets.dart';

/// Le calque de mise en avant (showcaseview) est posé au-dessus de toutes les pages. S'il est lancé pendant qu'une autre
/// page couvre celle de sa cible, il reste invisible mais capte le premier toucher, qui ferme le tutoriel. C'est le cas
/// quand un rappel de création (notification) ouvre le formulaire au-dessus de Mon suivi, encore en chargement.
///
/// [canStartShowcase] ne laisse donc lancer la mise en avant que quand la page de la cible est au premier plan et
/// immobile : une page qui revient au premier plan est animée, et la cible ne serait pas à sa place. Sinon, le widget
/// est reconstruit quand la page revient au premier plan, puis quand son animation se termine.
mixin ShowcaseRouteGuard<T extends StatefulWidget> on State<T> {
  Animation<double>? _awaitedAnimation;

  bool canStartShowcase() {
    if (!mounted) return false;
    // Dépendre de la route reconstruit le widget quand elle redevient la page au premier plan.
    final route = ModalRoute.of(context);
    if (route == null) return true;
    if (!route.isCurrent) return false;
    final animation = route.secondaryAnimation;
    if (animation == null || animation.isDismissed) return true;
    _rebuildWhenDismissed(animation);
    return false;
  }

  void _rebuildWhenDismissed(Animation<double> animation) {
    if (_awaitedAnimation == animation) return;
    _awaitedAnimation?.removeStatusListener(_onAnimationStatusChanged);
    _awaitedAnimation = animation..addStatusListener(_onAnimationStatusChanged);
  }

  void _onAnimationStatusChanged(AnimationStatus status) {
    if (!status.isDismissed) return;
    _awaitedAnimation?.removeStatusListener(_onAnimationStatusChanged);
    _awaitedAnimation = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _awaitedAnimation?.removeStatusListener(_onAnimationStatusChanged);
    super.dispose();
  }
}
