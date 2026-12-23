part of 'compteur_anneaux.dart';

/// Deux anneaux de 9 px (maquette : rayons 31,5 et 20,5 dans 72 px, bouts droits), départ en haut, sens horaire.
/// [lueurRealisees], [lueurValidees] (0 → 1) : point blanc au bout de l'anneau pendant qu'il avance.
/// [etincelles], [orbite], [onde] (0 → 1, ou null) : 3 étoiles au bout de l'anneau extérieur, 6 étoiles qui tournent
/// autour de l'emoji, onde autour des anneaux qui « respirent ».
class _Anneaux extends CustomPainter {
  const _Anneaux({
    required this.realisees,
    required this.validees,
    this.lueurRealisees = 0,
    this.lueurValidees = 0,
    this.etincelles,
    this.orbite,
    this.onde,
  });

  final double realisees;
  final double validees;
  final double lueurRealisees;
  final double lueurValidees;
  final double? etincelles;
  final double? orbite;
  final double? onde;

  static const _epaisseur = 9.0;
  static const _rayonRealisees = 31.5;
  static const _rayonValidees = 20.5;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final echelle = size.shortestSide / 72;
    final onde = this.onde;
    final etincelles = this.etincelles;
    final orbite = this.orbite;
    if (onde != null) _onde(canvas, centre, echelle, onde);
    canvas.save();
    if (onde != null) {
      final pulsation = _etapes(math.min(onde * 1.5, 1), const [(0, 1), (.4, 1.1), (.7, .97), (1, 1)]);
      canvas
        ..translate(centre.dx, centre.dy)
        ..scale(pulsation)
        ..translate(-centre.dx, -centre.dy);
    }
    _anneau(
      canvas,
      centre,
      _rayonRealisees * echelle,
      realisees,
      _CompteurCouleurs.realisees,
      echelle,
      lueurRealisees,
    );
    _anneau(canvas, centre, _rayonValidees * echelle, validees, _CompteurCouleurs.validees, echelle, lueurValidees);
    canvas.restore();
    if (etincelles != null && realisees > 0) {
      _etincelles(canvas, centre, _rayonRealisees * echelle, echelle, etincelles);
    }
    if (orbite != null) _orbite(canvas, centre, echelle, orbite);
  }

  void _anneau(Canvas canvas, Offset centre, double rayon, double part, Color couleur, double echelle, double lueur) {
    final pinceau = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _epaisseur * echelle;
    canvas.drawCircle(centre, rayon, pinceau..color = _CompteurCouleurs.piste);
    if (part <= 0) return;
    final angle = 2 * math.pi * part;
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: rayon),
      -math.pi / 2,
      angle,
      false,
      pinceau..color = couleur,
    );
    if (lueur <= 0) return;
    final bout = centre + Offset(math.cos(angle - math.pi / 2), math.sin(angle - math.pi / 2)) * rayon;
    canvas.drawCircle(bout, 2.4 * echelle, Paint()..color = Colors.white.withValues(alpha: 0.9 * lueur));
  }

  void _etincelles(Canvas canvas, Offset centre, double rayon, double echelle, double t) {
    final angle = -math.pi / 2 + 2 * math.pi * realisees;
    final bout = centre + Offset(math.cos(angle), math.sin(angle)) * rayon;
    final opacite = (1 - t).clamp(0.0, 1.0);
    final pinceau = Paint()..color = DsfrColors.greenBourgeon925.withValues(alpha: opacite);
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 * echelle
      ..color = _CompteurCouleurs.realisees.withValues(alpha: opacite);
    for (var i = 0; i < 3; i++) {
      final direction = angle + (i - 1) * 0.9;
      final position = bout + Offset(math.cos(direction), math.sin(direction)) * (6 + 14 * t) * echelle;
      final etoile = _etoile(position, (2.5 + 2.5 * math.sin(t * math.pi)) * echelle);
      canvas
        ..drawPath(etoile, pinceau)
        ..drawPath(etoile, contour);
    }
  }

  void _orbite(Canvas canvas, Offset centre, double echelle, double t) {
    final opacite = (1 - t * t).clamp(0.0, 1.0);
    final distance = (14 + 26 * Curves.easeOutCubic.transform(t)) * echelle;
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3 + t * 2.2;
      final etoile = _etoile(
        centre + Offset(math.cos(angle), math.sin(angle)) * distance,
        (2 + 3 * math.sin(t * math.pi)) * echelle,
      );
      final jaune = i.isOdd;
      canvas
        ..drawPath(
          etoile,
          Paint()
            ..color = (jaune ? DsfrColors.yellowTournesol850 : DsfrColors.greenBourgeon925).withValues(alpha: opacite),
        )
        ..drawPath(
          etoile,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1 * echelle
            ..color = (jaune ? DsfrColors.yellowTournesol850Hover : _CompteurCouleurs.validees).withValues(
              alpha: opacite,
            ),
        );
    }
  }

  void _onde(Canvas canvas, Offset centre, double echelle, double t) {
    canvas.drawCircle(
      centre,
      // 36 + 12 : l'onde s'arrête juste avant le bord de la carte (13 px autour des anneaux).
      (36 + 12 * Curves.easeOutCubic.transform(t)) * echelle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * (1 - t) * echelle
        ..color = _CompteurCouleurs.validees.withValues(alpha: 0.6 * (1 - t)),
    );
  }

  Path _etoile(Offset centre, double rayon) {
    final chemin = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? rayon : rayon * 0.35;
      final a = -math.pi / 2 + i * math.pi / 4;
      final point = centre + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? chemin.moveTo(point.dx, point.dy) : chemin.lineTo(point.dx, point.dy);
    }
    return chemin..close();
  }

  @override
  bool shouldRepaint(covariant _Anneaux oldDelegate) {
    return oldDelegate.realisees != realisees ||
        oldDelegate.validees != validees ||
        oldDelegate.lueurRealisees != lueurRealisees ||
        oldDelegate.lueurValidees != lueurValidees ||
        oldDelegate.etincelles != etincelles ||
        oldDelegate.orbite != orbite ||
        oldDelegate.onde != onde;
  }
}
