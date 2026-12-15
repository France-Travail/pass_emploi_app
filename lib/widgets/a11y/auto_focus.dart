import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

extension GlobayKeyA11yExt on GlobalKey {
  void requestA11yFocus() {
    currentContext?.findRenderObject()?.sendSemanticsEvent(FocusSemanticEvent());
  }

  void requestFocusDelayed({Duration? duration}) {
    Future.delayed(duration ?? Duration(milliseconds: 100), () {
      currentContext?.findRenderObject()?.sendSemanticsEvent(FocusSemanticEvent());
    });
  }
}

extension FocusNodeA11yExt on FocusNode {
  /// Déplace le focus clavier puis notifie le lecteur d'écran (nom, rôle, valeur).
  void requestFocusWithA11y({Duration? delay}) {
    requestFocus();
    Future.delayed(delay ?? const Duration(milliseconds: 100), () {
      context?.findRenderObject()?.sendSemanticsEvent(FocusSemanticEvent());
    });
  }
}

/// Déplace le focus du lecteur d'écran sur [child] à son affichage.
///
/// Crée un nœud sémantique dédié (`container`) : à placer AU-DESSUS d'un `Semantics(headingLevel: …)`,
/// jamais en dessous, sinon le texte est isolé dans ce nœud et perd son rôle de titre.
class AutoFocusA11y extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final Duration? duration;

  const AutoFocusA11y({
    super.key,
    required this.child,
    this.enabled = true,
    this.duration,
  });

  @override
  State<AutoFocusA11y> createState() => _AutoFocusA11yState();

  static DateTime? _lastRequest;

  /// Vrai dans les 3 secondes qui suivent l'affichage d'un [AutoFocusA11y] (ouverture d'un écran) : le focus que le
  /// lecteur d'écran donne alors à un élément est celui demandé par l'application, pas un déplacement de l'utilisateur.
  static bool get justRequested {
    final last = _lastRequest;
    if (last == null) return false;
    final elapsed = clock.now().difference(last);
    return elapsed >= Duration.zero && elapsed < const Duration(seconds: 3);
  }
}

class _AutoFocusA11yState extends State<AutoFocusA11y> {
  final GlobalKey globalKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AutoFocusA11y._lastRequest = clock.now();
        globalKey.requestFocusDelayed(duration: widget.duration);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Le focus doit viser un nœud sémantique propre au widget : sans `container`, l'événement
    // remonte au premier ancêtre qui en possède un (la page) et le focus ne se déplace pas.
    return Semantics(
      key: globalKey,
      container: true,
      explicitChildNodes: true,
      child: widget.child,
    );
  }
}
