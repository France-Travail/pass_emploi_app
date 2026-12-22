import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';

/// Pile de cartes : la carte du dessus suit le doigt et part à droite (J'aime) ou à gauche (Je passe).
/// Les boutons de la page déclenchent le même départ via [OrientationCardStackState.swipe] : le geste n'est jamais le
/// seul moyen de décider. Chaque carte porte une clé propre : la pile revient au centre quand la clé change.
class OrientationCardStack extends StatefulWidget {
  const OrientationCardStack({
    super.key,
    required this.current,
    required this.next,
    required this.onSwiped,
  });

  final Widget current;
  final Widget? next;
  final void Function(DecisionProposition decision, {required bool byGesture}) onSwiped;

  @override
  State<OrientationCardStack> createState() => OrientationCardStackState();
}

class OrientationCardStackState extends State<OrientationCardStack> with SingleTickerProviderStateMixin {
  static const _swipeThreshold = 0.3;
  static const _swipeVelocity = 800.0;
  static const _maxRotation = 0.25;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;
  bool _isLeaving = false;

  Offset get _offset => Offset.lerp(_from, _to, Curves.easeOut.transform(_controller.value))!;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> swipe(DecisionProposition decision, {bool byGesture = false}) async {
    if (_isLeaving) return;
    _isLeaving = true;
    final width = context.size?.width ?? MediaQuery.sizeOf(context).width;
    final direction = decision == DecisionProposition.aime ? 1 : -1;
    await _animateTo(Offset(direction * width * 1.5, 0));
    if (!mounted) return;
    widget.onSwiped(decision, byGesture: byGesture);
  }

  // La carte partie reste hors de l'écran jusqu'à l'arrivée de la suivante : sinon elle réapparaîtrait le temps
  // d'une image.
  @override
  void didUpdateWidget(OrientationCardStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current.key == widget.current.key) return;
    _controller.value = 0;
    _from = Offset.zero;
    _to = Offset.zero;
    _isLeaving = false;
  }

  Future<void> _animateTo(Offset target) async {
    _from = _offset;
    _to = target;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    await _controller.forward(from: 0);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_isLeaving) return;
    final current = _offset;
    setState(() {
      _controller.value = 0;
      _from = _to = current + Offset(details.delta.dx, 0);
    });
  }

  void _onDragEnd(DragEndDetails details, double width) {
    if (_isLeaving) return;
    final dx = _offset.dx;
    final velocity = details.primaryVelocity ?? 0;
    final leaves = dx.abs() > width * _swipeThreshold || velocity.abs() > _swipeVelocity;
    if (leaves) {
      final towardsRight = dx.abs() > width * _swipeThreshold ? dx > 0 : velocity > 0;
      swipe(towardsRight ? DecisionProposition.aime : DecisionProposition.passe, byGesture: true);
    } else {
      _animateTo(Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final offset = _offset;
            final progress = (offset.dx.abs() / width).clamp(0.0, 1.0);
            return Stack(
              children: [
                if (widget.next case final next?)
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: Transform.scale(
                        scale: 0.95 + 0.05 * progress,
                        child: RepaintBoundary(child: next),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: GestureDetector(
                    onHorizontalDragUpdate: _onDragUpdate,
                    onHorizontalDragEnd: (details) => _onDragEnd(details, width),
                    child: Transform.translate(
                      offset: offset,
                      child: Transform.rotate(
                        angle: _maxRotation * offset.dx / width,
                        child: Stack(
                          children: [
                            Positioned.fill(child: RepaintBoundary(child: widget.current)),
                            if (offset.dx != 0) _DecisionBadge(towardsRight: offset.dx > 0, opacity: progress),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _DecisionBadge extends StatelessWidget {
  const _DecisionBadge({required this.towardsRight, required this.opacity});

  final bool towardsRight;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: Margins.spacing_base,
      left: towardsRight ? Margins.spacing_base : null,
      right: towardsRight ? null : Margins.spacing_base,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: math.min(1.0, opacity * 3),
          child: DsfrBadge(
            label: towardsRight ? Strings.orientationJaime : Strings.orientationJePasse,
            type: towardsRight ? DsfrBadgeType.success : DsfrBadgeType.information,
            size: DsfrComponentSize.sm,
            withIcon: true,
          ),
        ),
      ),
    );
  }
}
