part of 'compteur_anneaux.dart';

// Chorégraphie, en ms : anneau des heures réalisées de 0 à 900, des heures validées de 150 à 1 050 (les chiffres
// défilent avec), message de 600 à 950 ; puis la réaction sur 1 000 (emoji, étincelles, onde, confettis à 180).
const _remplissageMs = 1050;
const _finRealisees = 900 / _remplissageMs;
const _debutValidees = 150 / _remplissageMs;
const _apparitionMessage = Interval(600 / _remplissageMs, 950 / _remplissageMs, curve: Curves.easeOutCubic);
const _changement = Duration(milliseconds: 360);
const _sortie = Duration(milliseconds: 180);
final _echelleEmoji = Tween<double>(begin: 0.85, end: 1);

// Changement de palier : le nouvel emoji grandit un peu en apparaissant.
Widget _transitionEmoji(Widget child, Animation<double> animation) {
  return FadeTransition(
    opacity: animation,
    child: ScaleTransition(scale: _echelleEmoji.animate(animation), child: child),
  );
}

// Changement de palier : le nouveau message monte en apparaissant, l'ancien continue de monter en s'effaçant.
Widget _transitionMessage(Widget child, Animation<double> animation) {
  return FadeTransition(
    opacity: animation,
    child: AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final sens = animation.status == AnimationStatus.reverse ? -1 : 1;
        return FractionalTranslation(translation: Offset(0, 0.2 * sens * (1 - animation.value)), child: child);
      },
      child: child,
    ),
  );
}

Widget _empilerMessages(Widget? actuel, List<Widget> precedents) {
  return Stack(alignment: Alignment.topLeft, children: [...precedents, ?actuel]);
}

class _Geste extends StatelessWidget {
  const _Geste({super.key, required this.reaction, required this.pose, required this.child});

  final Animation<double> reaction;
  final _Pose Function(double t) pose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: reaction,
      builder: (context, child) => pose(reaction.value).appliquer(child!),
      child: child,
    );
  }
}

class _Pose {
  const _Pose({this.dx = 0, this.dy = 0, this.degres = 0, this.echelleX = 1, this.echelleY = 1, this.opacite = 1});

  const _Pose.echelle(double echelle, {double degres = 0}) : this(echelleX: echelle, echelleY: echelle, degres: degres);

  final double dx;
  final double dy;
  final double degres;
  final double echelleX;
  final double echelleY;
  final double opacite;

  Widget appliquer(Widget child) {
    return Opacity(
      opacity: opacite.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.rotate(
          angle: degres * math.pi / 180,
          child: Transform.scale(scaleX: echelleX, scaleY: echelleY, child: child),
        ),
      ),
    );
  }
}

/// Réaction de l'emoji du centre, selon le palier ([t] de 0 à 1 sur 1 s).
_Pose _poseEmoji(PalierHeures palier, double t) {
  if (t <= 0 || t >= 1) return const _Pose();
  switch (palier) {
    case PalierHeures.aucune:
      // 😶 hésite, puis se penche vers le jeune.
      return _Pose(
        dx: _etapes(t, const [(0, 0), (.15, -2), (.35, 2), (.5, -1), (.75, 0)]),
        degres: _etapes(t, const [(0, 0), (.15, -8), (.35, 8), (.5, -4), (.75, 0)]),
        echelleX: _etapes(t, const [(0, 1), (.5, 1), (.75, 1.15), (1, 1)]),
        echelleY: _etapes(t, const [(0, 1), (.5, 1), (.75, 1.15), (1, 1)]),
      );
    case PalierHeures.debut:
      // 🙂 hoche la tête.
      final u = t / .7;
      if (u >= 1) return const _Pose();
      return _Pose(dy: _etapes(u, const [(0, 0), (.25, 3), (.5, 0), (.75, 2), (1, 0)]));
    case PalierHeures.effort:
      // 😊 sautille.
      final u = t / .7;
      if (u >= 1) return const _Pose();
      return _Pose(
        dy: _etapes(u, const [(0, 0), (.35, -8), (.62, 0), (.82, -2), (1, 0)]),
        echelleX: _etapes(u, const [(0, 1), (.35, .94), (.62, 1.12), (.82, 1), (1, 1)]),
        echelleY: _etapes(u, const [(0, 1), (.35, 1.08), (.62, .88), (.82, 1), (1, 1)]),
      );
    case PalierHeures.objectif:
    case PalierHeures.depasse:
      // 😃 et 🤩 bondissent.
      final u = t / .8;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(
        _etapes(u, const [(0, 1), (.3, 1.55), (.6, .9), (.8, 1.06), (1, 1)]),
        degres: _etapes(u, const [(0, 0), (.3, -8), (.6, 4), (.8, 0), (1, 0)]),
      );
  }
}

/// Réaction de l'emoji du message ([t] de 0 à 1 sur 1 s).
_Pose _poseEmojiDuMessage(PalierHeures palier, double t) {
  if (t <= 0 || t >= 1) return const _Pose();
  switch (palier) {
    case PalierHeures.aucune:
      // 🚀 décolle, puis revient par en bas.
      return _Pose(
        dx: _etapes(t, const [(0, 0), (.2, -1), (.5, 8), (.501, -8), (1, 0)]),
        dy: _etapes(t, const [(0, 0), (.2, 1), (.5, -9), (.501, 9), (1, 0)]),
        opacite: _etapes(t, const [(0, 1), (.2, 1), (.5, 0), (.501, 0), (1, 1)]),
      );
    case PalierHeures.debut:
      // 💪 se contracte deux fois.
      final u = t / .8;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(
        _etapes(u, const [(0, 1), (.3, 1.25), (.55, 1), (.75, 1.15), (1, 1)]),
        degres: _etapes(u, const [(0, 0), (.3, -18), (.55, 0), (.75, -12), (1, 0)]),
      );
    case PalierHeures.effort:
      // 🌟 scintille.
      final u = t / .9;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(
        _etapes(u, const [(0, 1), (.5, 1.4), (1, 1)]),
        degres: _etapes(u, const [(0, 0), (.5, 25), (1, 0)]),
      );
    case PalierHeures.objectif:
      // 🎉 éclate.
      final u = t / .8;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(
        _etapes(u, const [(0, 1), (.35, 1.5), (.7, .95), (1, 1)]),
        degres: _etapes(u, const [(0, 0), (.35, -15), (.7, 8), (1, 0)]),
      );
    case PalierHeures.depasse:
      // 👏 applaudit deux fois.
      final u = t / .8;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(_etapes(u, const [(0, 1), (.2, 1.3), (.4, 1), (.6, 1.3), (.8, 1), (1, 1)]));
  }
}

/// Valeur à l'instant [t] d'une animation par étapes (moment de 0 à 1, valeur), adoucie entre deux étapes.
double _etapes(double t, List<(double, double)> etapes) {
  if (t <= etapes.first.$1) return etapes.first.$2;
  for (var i = 1; i < etapes.length; i++) {
    final (fin, arrivee) = etapes[i];
    if (t <= fin) {
      final (debut, depart) = etapes[i - 1];
      final avancee = fin == debut ? 1.0 : (t - debut) / (fin - debut);
      return depart + (arrivee - depart) * Curves.easeInOut.transform(avancee);
    }
  }
  return etapes.last.$2;
}
