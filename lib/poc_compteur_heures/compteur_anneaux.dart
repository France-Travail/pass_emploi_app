import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

// POC compteur d'heures de l'agenda (maquette Figma POC-DSFR, « 01b - Agenda · Compteur compact – Anneaux », 02/12/2026).
// Anneau extérieur = heures réalisées, intérieur = heures validées, sur l'objectif de 15 h de la semaine. Pas de texte
// d'encouragement (trop de place) : l'animation encourage. Les anneaux se remplissent, l'emoji salue et des étincelles
// partent du bout de l'anneau ; à 15 h validées, des confettis, une fois par semaine (à chaque fois en démo).

const pocObjectifHeures = 15;

abstract final class PocCompteurCouleurs {
  // DSFR Chart, couleurs catégorielles de la maquette : 6 (réalisées) et 4 thème sombre (validées).
  static const realisees = Color(0xFFB478F1);
  static const validees = Color(0xFF00828A);
  // DSFR $grey-925 : partie non remplie des anneaux.
  static const piste = Color(0xFFE5E5E5);
}

/// Emoji du centre, selon les heures validées (choix du 02/12/2026).
String pocEmojiPourHeuresValidees(double heuresValidees) {
  if (heuresValidees < 1) return '🌱';
  if (heuresValidees < 6) return '🙂';
  if (heuresValidees < 10) return '😊';
  if (heuresValidees < pocObjectifHeures) return '💪';
  return '🎉';
}

/// Démo : un appui sur la carte fait défiler ces heures (réalisées, validées), après celles du fichier de démo.
const pocHeuresDeDemo = [(16.0, 15.0), (0.0, 0.0)];

String _heures(double heures) => '${heures.toInt()}h';

String _libelle(double heures, String singulier) => heures.toInt() > 1 ? '${singulier}s' : singulier;

String _a11yHeures(double heures, String adjectif) {
  final nombre = heures.toInt();
  return nombre > 1 ? '$nombre heures ${adjectif}s' : '$nombre heure $adjectif';
}

class PocCompteurAnneaux extends StatefulWidget {
  const PocCompteurAnneaux({
    super.key,
    required this.heuresRealisees,
    required this.heuresValidees,
    required this.mention,
    this.heuresEnCoursDeCalcul,
    this.modeDemo = false,
  });

  final double heuresRealisees;
  final double heuresValidees;

  /// « Objectif 15h · Actualisé il y a 5 min ».
  final String mention;
  final String? heuresEnCoursDeCalcul;
  final bool modeDemo;

  @override
  State<PocCompteurAnneaux> createState() => _PocCompteurAnneauxState();
}

class _PocCompteurAnneauxState extends State<PocCompteurAnneaux> with TickerProviderStateMixin {
  static const _stockage = FlutterSecureStorage();

  late final AnimationController _remplissage = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  late final AnimationController _salut = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  final ConfettiController _confettis = ConfettiController(duration: const Duration(milliseconds: 900));
  // Les confettis partent de la carte et retombent sur toute la page, au-dessus de l'agenda (couche de l'app).
  final OverlayPortalController _fete = OverlayPortalController();
  // Haut de la carte, dans la couche de l'app, au moment de la fête.
  Offset _origineFete = Offset.zero;

  // Démo : -1 = heures du fichier de démo, puis les cas de [pocHeuresDeDemo].
  int _casDeDemo = -1;

  double get _realisees => _casDeDemo < 0 ? widget.heuresRealisees : pocHeuresDeDemo[_casDeDemo].$1;

  double get _validees => _casDeDemo < 0 ? widget.heuresValidees : pocHeuresDeDemo[_casDeDemo].$2;

  bool get _objectifAtteint => _validees >= pocObjectifHeures;

  @override
  void initState() {
    super.initState();
    _remplissage.addStatusListener((status) {
      if (status == AnimationStatus.completed) _apresRemplissage();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _jouer());
  }

  @override
  void didUpdateWidget(covariant PocCompteurAnneaux oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.heuresRealisees != widget.heuresRealisees || oldWidget.heuresValidees != widget.heuresValidees) {
      _jouer();
    }
  }

  @override
  void dispose() {
    _remplissage.dispose();
    _salut.dispose();
    _confettis.dispose();
    super.dispose();
  }

  // A11y 13.x : « réduire les animations » du téléphone affiche directement l'état final, sans fête ni étincelles.
  bool get _sansAnimation => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _jouer() {
    if (!mounted) return;
    // Les confettis d'avant (démo : changement d'heures) s'arrêtent et disparaissent.
    _confettis.stop(clearAllParticles: true);
    if (_fete.isShowing) _fete.hide();
    if (_sansAnimation) {
      _remplissage.value = 1;
      _salut.value = 0;
      return;
    }
    _salut.value = 0;
    _remplissage.forward(from: 0);
  }

  Future<void> _apresRemplissage() async {
    if (!mounted || _sansAnimation) return;
    _salut.forward(from: 0);
    if (!_objectifAtteint || !await _feterCetteSemaine() || !mounted) return;
    final couche = Overlay.maybeOf(context)?.context.findRenderObject();
    final carte = context.findRenderObject();
    if (couche is! RenderBox || carte is! RenderBox || !carte.hasSize) return;
    _origineFete = couche.globalToLocal(carte.localToGlobal(Offset(carte.size.width / 2, 0)));
    _fete.show();
    _confettis.play();
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (mounted && _fete.isShowing && _confettis.state != ConfettiControllerState.playing) _fete.hide();
    });
  }

  // Les confettis partent une fois par semaine sur un vrai compte, à chaque fois en démo.
  Future<bool> _feterCetteSemaine() async {
    if (widget.modeDemo) return true;
    final cle = 'poc_compteur_heures_fete_${_semaine(DateTime.now())}';
    try {
      if (await _stockage.read(key: cle) == 'oui') return false;
      await _stockage.write(key: cle, value: 'oui');
    } catch (_) {
      // Stockage indisponible (tests) : on fête quand même.
    }
    return mounted;
  }

  static String _semaine(DateTime date) {
    final lundi = DateTime(date.year, date.month, date.day).subtract(Duration(days: date.weekday - 1));
    return '${lundi.year}-${lundi.month.toString().padLeft(2, '0')}-${lundi.day.toString().padLeft(2, '0')}';
  }

  void _casSuivant() {
    setState(() => _casDeDemo = _casDeDemo + 1 >= pocHeuresDeDemo.length ? -1 : _casDeDemo + 1);
    _jouer();
  }

  @override
  Widget build(BuildContext context) {
    final realisees = _realisees;
    final validees = _validees;
    final mentionStyle = DsfrTextStyle.bodyXs(
      color: DsfrColorDecisions.textMentionGrey(context),
    ).copyWith(height: 20 / 12);
    final anneaux = ExcludeSemantics(
      child: SizedBox.square(
        dimension: 72,
        child: AnimatedBuilder(
          animation: Listenable.merge([_remplissage, _salut]),
          builder: (context, _) {
            final avancement = Curves.easeOutCubic.transform(_remplissage.value);
            return CustomPaint(
              painter: _Anneaux(
                realisees: math.min(realisees / pocObjectifHeures, 1) * avancement,
                validees: math.min(validees / pocObjectifHeures, 1) * avancement,
                etincelles: _objectifAtteint ? 0 : _salut.value,
              ),
              child: Center(
                child: Transform.scale(
                  scale: 1 + 0.35 * math.sin(_salut.value * math.pi),
                  child: Text(
                    pocEmojiPourHeuresValidees(validees),
                    style: TextStyle(
                      fontSize: 20,
                      height: 1,
                      fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? 'Apple Color Emoji' : null,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    final chiffres = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LigneHeures(
          couleur: PocCompteurCouleurs.realisees,
          heures: _heures(realisees),
          libelle: _libelle(realisees, 'réalisée'),
          a11y: _a11yHeures(realisees, 'réalisée'),
        ),
        const SizedBox(height: 2),
        _LigneHeures(
          couleur: PocCompteurCouleurs.validees,
          heures: _heures(validees),
          libelle: _libelle(validees, 'validée'),
          a11y: _a11yHeures(validees, 'validée'),
        ),
        const SizedBox(height: 2),
        Text(widget.mention, style: mentionStyle),
        if (widget.heuresEnCoursDeCalcul != null)
          Text(
            widget.heuresEnCoursDeCalcul!,
            semanticsLabel: widget.heuresEnCoursDeCalcul!.removeEmojisForScreenReaders(),
            style: mentionStyle,
          ),
      ],
    );
    // A11y 8.2 : texte agrandi, les anneaux passent au-dessus des chiffres, qui gardent toute la largeur.
    final contenu = A11yUtils.withTextScale(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [anneaux, const SizedBox(height: 12), chiffres],
          )
        : Row(
            children: [
              anneaux,
              const SizedBox(width: 16),
              Expanded(child: chiffres),
            ],
          );
    final carte = OverlayPortal(
      controller: _fete,
      overlayChildBuilder: (context) => Positioned(
        left: _origineFete.dx,
        top: _origineFete.dy,
        child: IgnorePointer(
          child: ConfettiWidget(
            confettiController: _confettis,
            blastDirectionality: BlastDirectionality.explosive,
            // Sinon, sous 60 images par seconde (émulateur, téléphone modeste), aucun confetti ne part.
            pauseEmissionOnLowFrameRate: false,
            emissionFrequency: 0.12,
            numberOfParticles: 20,
            maxBlastForce: 30,
            minBlastForce: 10,
            gravity: 0.3,
            minimumSize: const Size(8, 5),
            maximumSize: const Size(14, 8),
            colors: const [
              PocCompteurCouleurs.realisees,
              PocCompteurCouleurs.validees,
              DsfrColors.greenBourgeon925,
              DsfrColors.purpleGlycine850,
              DsfrColors.blueFranceSun113,
            ],
          ),
        ),
      ),
      child: contenu,
    );
    if (!widget.modeDemo) return carte;
    // Démo : un appui fait défiler 3 cas (heures de la démo, objectif atteint, semaine vide).
    return Semantics(
      button: true,
      hint: 'Démo : changer les heures',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _casSuivant,
        child: carte,
      ),
    );
  }
}

class _LigneHeures extends StatelessWidget {
  const _LigneHeures({required this.couleur, required this.heures, required this.libelle, required this.a11y});

  final Color couleur;
  final String heures;
  final String libelle;
  final String a11y;

  @override
  Widget build(BuildContext context) {
    final texte = DsfrColorDecisions.textTitleGrey(context);
    // A11y : une seule annonce par ligne (ex. « 10 heures réalisées »).
    return Semantics(
      container: true,
      label: a11y,
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            heures,
            style: DsfrTextStyle.bodyMdBold(color: texte).copyWith(height: 24 / 16),
          ),
          const SizedBox(width: 6),
          // Le mot rapetisse si besoin plutôt que d'être coupé.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                libelle,
                style: DsfrTextStyle.bodyMd(color: texte).copyWith(height: 24 / 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Deux anneaux de 9 px (maquette : rayons 31,5 et 20,5 dans 72 px), départ en haut, sens horaire, bouts arrondis.
/// [etincelles] (0 → 1) : 3 petites étoiles qui partent du bout de l'anneau extérieur puis s'effacent.
class _Anneaux extends CustomPainter {
  const _Anneaux({required this.realisees, required this.validees, required this.etincelles});

  final double realisees;
  final double validees;
  final double etincelles;

  static const _epaisseur = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final echelle = size.shortestSide / 72;
    _anneau(canvas, centre, 31.5 * echelle, realisees, PocCompteurCouleurs.realisees, echelle);
    _anneau(canvas, centre, 20.5 * echelle, validees, PocCompteurCouleurs.validees, echelle);
    if (etincelles > 0 && etincelles < 1 && realisees > 0) _etincelles(canvas, centre, 31.5 * echelle, echelle);
  }

  void _anneau(Canvas canvas, Offset centre, double rayon, double part, Color couleur, double echelle) {
    final rect = Rect.fromCircle(center: centre, radius: rayon);
    final pinceau = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _epaisseur * echelle
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, pinceau..color = PocCompteurCouleurs.piste);
    if (part <= 0) return;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * part, false, pinceau..color = couleur);
  }

  void _etincelles(Canvas canvas, Offset centre, double rayon, double echelle) {
    final angle = -math.pi / 2 + 2 * math.pi * realisees;
    final bout = centre + Offset(math.cos(angle), math.sin(angle)) * rayon;
    final opacite = (1 - etincelles).clamp(0.0, 1.0);
    final pinceau = Paint()..color = DsfrColors.greenBourgeon925.withValues(alpha: opacite);
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 * echelle
      ..color = PocCompteurCouleurs.realisees.withValues(alpha: opacite);
    for (var i = 0; i < 3; i++) {
      final direction = angle + (i - 1) * 0.9;
      final distance = (6 + 14 * etincelles) * echelle;
      final position = bout + Offset(math.cos(direction), math.sin(direction)) * distance;
      final taille = (2.5 + 2.5 * math.sin(etincelles * math.pi)) * echelle;
      final etoile = _etoile(position, taille);
      canvas.drawPath(etoile, pinceau);
      canvas.drawPath(etoile, contour);
    }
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
        oldDelegate.etincelles != etincelles;
  }
}
