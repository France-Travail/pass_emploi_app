import 'dart:async';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

// POC compteur d'heures de l'agenda (maquette Figma POC-DSFR, section 412:19831, 03/12/2026).
// Anneau extérieur = heures réalisées, intérieur = heures validées, sur l'objectif de 15 h de la semaine.
// L'emoji et le message suivent les heures validées. L'animation ne se joue que la première fois de la semaine ou quand
// les heures ont bougé (en démo : à chaque fois). Rien ne bouge avec « réduire les animations ».

const pocObjectifHeures = 15;

abstract final class PocCompteurCouleurs {
  // DSFR Chart, couleurs catégorielles de la maquette : 6 (réalisées) et 4 thème sombre (validées).
  static const realisees = Color(0xFFB478F1);
  static const validees = Color(0xFF00828A);
  // DSFR $grey-925 : partie non remplie des anneaux.
  static const piste = Color(0xFFE5E5E5);
}

/// Les 5 états de la maquette, selon les heures validées. Choix du 03/12/2026 : 🙂 dès 1 h.
enum PocPalierHeures {
  aucune(emoji: '😶', texte: 'Commence tes actions', emojiDuMessage: '🚀'),
  debut(emoji: '🙂', texte: 'Bon début, continue', emojiDuMessage: '💪'),
  effort(emoji: '😊', texte: 'Encore un petit effort', emojiDuMessage: '🌟'),
  objectif(emoji: '😃', texte: 'Bravo 15h validées\u00A0!', emojiDuMessage: '🎉', emojiAvant: true),
  depasse(emoji: '🤩', texte: 'Objectif dépassé. Bravo', emojiDuMessage: '👏');

  const PocPalierHeures({
    required this.emoji,
    required this.texte,
    required this.emojiDuMessage,
    this.emojiAvant = false,
  });

  final String emoji;
  final String texte;
  final String emojiDuMessage;
  final bool emojiAvant;

  /// Sur les heures affichées : 15,5 h validées s'affichent « 15h », le message est donc « Bravo 15h validées ! ».
  static PocPalierHeures pour(double heuresValidees) {
    final heures = heuresValidees.floor();
    if (heures < 1) return aucune;
    if (heures < 10) return debut;
    if (heures < pocObjectifHeures) return effort;
    if (heures == pocObjectifHeures) return objectif;
    return depasse;
  }

  String get message => emojiAvant ? '$emojiDuMessage\u00A0$texte' : '$texte\u00A0$emojiDuMessage';

  bool get objectifAtteint => this == objectif || this == depasse;
}

/// Démo : un appui sur la carte fait défiler ces heures (réalisées, validées), après celles du fichier de démo.
const pocHeuresDeDemo = [(12.0, 10.0), (15.0, 15.0), (27.0, 25.0), (0.0, 0.0)];

/// Lundi de la semaine de [date] (« 2026-11-30 ») : le compteur repart à zéro chaque lundi.
String pocSemaine(DateTime date) {
  final lundi = DateTime(date.year, date.month, date.day - (date.weekday - 1));
  return '${lundi.year}-${lundi.month.toString().padLeft(2, '0')}-${lundi.day.toString().padLeft(2, '0')}';
}

/// Ce que le téléphone retient du compteur, par semaine : les heures déjà montrées au jeune (l'animation ne se rejoue
/// que si elles ont bougé) et la fête des 15 h (une fois par semaine).
abstract final class PocCompteurMemoire {
  static const _stockage = FlutterSecureStorage();
  static final Map<String, (double, double)> _session = {};

  /// Faux dans les tests : seulement la mémoire de la session, sans le stockage du téléphone.
  @visibleForTesting
  static bool stockageActif = true;

  @visibleForTesting
  static void oublier() => _session.clear();

  static (double, double)? enSession(String semaine) => _session[semaine];

  static Future<(double, double)?> lire(String semaine) async {
    if (!stockageActif) return null;
    try {
      final morceaux = (await _stockage.read(key: _cleHeures(semaine)))?.split(';');
      if (morceaux == null || morceaux.length != 2) return null;
      final realisees = double.tryParse(morceaux[0]);
      final validees = double.tryParse(morceaux[1]);
      return realisees == null || validees == null ? null : (realisees, validees);
    } catch (_) {
      return null;
    }
  }

  static void retenir(String semaine, (double, double) heures) {
    _session[semaine] = heures;
    if (!stockageActif) return;
    unawaited(_stockage.write(key: _cleHeures(semaine), value: '${heures.$1};${heures.$2}').catchError((Object _) {}));
  }

  static Future<bool> premiereFeteDeLaSemaine(String semaine) async {
    if (!stockageActif) return true;
    final cle = 'poc_compteur_heures_fete_$semaine';
    try {
      if (await _stockage.read(key: cle) == 'oui') return false;
      await _stockage.write(key: cle, value: 'oui');
    } catch (_) {
      // Stockage indisponible : on fête quand même.
    }
    return true;
  }

  static String _cleHeures(String semaine) => 'poc_compteur_heures_vu_$semaine';
}

String _heures(double heures) => '${heures.floor()}h';

// Maquette : « 0h réalisées », le singulier seulement pour 1 h.
String _libelle(double heures, String singulier) => heures.floor() == 1 ? singulier : '${singulier}s';

String _a11yHeures(double heures, String adjectif) {
  final nombre = heures.floor();
  return nombre == 1 ? '1 heure $adjectif' : '$nombre heures ${adjectif}s';
}

TextStyle _styleEmoji(double taille) => TextStyle(
  fontSize: taille,
  height: 1,
  fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? 'Apple Color Emoji' : null,
);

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
  late final AnimationController _remplissage = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _remplissageMs),
  );
  late final CurvedAnimation _avanceeRealisees = CurvedAnimation(
    parent: _remplissage,
    curve: const Interval(0, _finRealisees, curve: Curves.easeOutQuart),
  );
  late final CurvedAnimation _avanceeValidees = CurvedAnimation(
    parent: _remplissage,
    curve: const Interval(_debutValidees, 1, curve: Curves.easeOutQuart),
  );
  late final AnimationController _reaction = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  final ConfettiController _confettis = ConfettiController(duration: const Duration(milliseconds: 900));
  // Les confettis partent de la carte et retombent sur toute la page, au-dessus de l'agenda (couche de l'app).
  final OverlayPortalController _fete = OverlayPortalController();
  Offset _origineFete = Offset.zero;
  Timer? _finDeFete;
  bool _feteAVenir = false;

  // Démo : -1 = heures du fichier de démo, puis les cas de [pocHeuresDeDemo].
  int _casDeDemo = -1;

  // Faux tant qu'on ne sait pas s'il faut animer (lecture du stockage) : la carte reste vide une image ou deux.
  bool _pret = false;
  (double, double) _depart = (0, 0);
  (double, double) _arrivee = (0, 0);
  bool _revelerMessage = false;
  // Change à chaque lecture : une réaction ou une fête d'avant ne part plus.
  int _lecture = 0;

  double get _realisees => _casDeDemo < 0 ? widget.heuresRealisees : pocHeuresDeDemo[_casDeDemo].$1;

  double get _validees => _casDeDemo < 0 ? widget.heuresValidees : pocHeuresDeDemo[_casDeDemo].$2;

  PocPalierHeures get _palier => PocPalierHeures.pour(_validees);

  (double, double) get _affichees => (
    _entre(_depart.$1, _arrivee.$1, _avanceeRealisees.value),
    _entre(_depart.$2, _arrivee.$2, _avanceeValidees.value),
  );

  // A11y 13.x : « réduire les animations » du téléphone affiche directement l'état final, sans fête.
  bool get _sansAnimation => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    _reaction.addListener(_feterAuBonMoment);
    WidgetsBinding.instance.addPostFrameCallback((_) => _demarrer());
  }

  @override
  void didUpdateWidget(covariant PocCompteurAnneaux oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changement =
        oldWidget.heuresRealisees != widget.heuresRealisees || oldWidget.heuresValidees != widget.heuresValidees;
    if (!changement || !_pret || _casDeDemo >= 0) return;
    if (!widget.modeDemo) PocCompteurMemoire.retenir(pocSemaine(DateTime.now()), (_realisees, _validees));
    _jouer(depuis: _affichees, revelerMessage: false);
  }

  @override
  void dispose() {
    _finDeFete?.cancel();
    _avanceeRealisees.dispose();
    _avanceeValidees.dispose();
    _remplissage.dispose();
    _reaction.dispose();
    _confettis.dispose();
    super.dispose();
  }

  void _demarrer() {
    if (!mounted) return;
    if (widget.modeDemo) return _jouer(depuis: (0, 0), revelerMessage: true);
    final semaine = pocSemaine(DateTime.now());
    final dejaVu = PocCompteurMemoire.enSession(semaine);
    if (dejaVu != null || !PocCompteurMemoire.stockageActif) return _decider(semaine, dejaVu);
    PocCompteurMemoire.lire(semaine).then((lu) {
      if (mounted) _decider(semaine, lu);
    });
  }

  // Choix du 03/12/2026 : la 1re fois de la semaine, les anneaux partent de zéro ; ensuite, seulement si les heures ont
  // bougé, depuis les heures d'avant. Sinon la carte s'affiche déjà remplie.
  void _decider(String semaine, (double, double)? dejaVu) {
    final heures = (_realisees, _validees);
    PocCompteurMemoire.retenir(semaine, heures);
    if (dejaVu == null) {
      _jouer(depuis: (0, 0), revelerMessage: true);
    } else if (dejaVu == heures) {
      _afficherSansAnimation();
    } else {
      _jouer(depuis: dejaVu, revelerMessage: false);
    }
  }

  void _jouer({required (double, double) depuis, required bool revelerMessage}) {
    if (_sansAnimation) return _afficherSansAnimation();
    final lecture = ++_lecture;
    _arreterLaFete();
    setState(() {
      _pret = true;
      _depart = depuis;
      _arrivee = (_realisees, _validees);
      _revelerMessage = revelerMessage;
    });
    _reaction.value = 0;
    _remplissage.forward(from: 0).then((_) {
      if (mounted && lecture == _lecture) _reagir();
    });
  }

  void _afficherSansAnimation() {
    _lecture++;
    _arreterLaFete();
    setState(() {
      _pret = true;
      _arrivee = (_realisees, _validees);
      _depart = _arrivee;
      _revelerMessage = false;
    });
    _remplissage.value = 1;
    _reaction.value = 0;
  }

  void _reagir() {
    if (_sansAnimation) return;
    final atteint = _palier.objectifAtteint;
    _feteAVenir = atteint;
    if (atteint) unawaited(HapticFeedback.mediumImpact().catchError((Object _) {}));
    _reaction.forward(from: 0);
  }

  // Les confettis partent juste après l'onde.
  void _feterAuBonMoment() {
    if (!_feteAVenir || _reaction.value < 0.18) return;
    _feteAVenir = false;
    unawaited(_feter());
  }

  Future<void> _feter() async {
    final lecture = _lecture;
    final semaine = pocSemaine(DateTime.now());
    if (!widget.modeDemo && !await PocCompteurMemoire.premiereFeteDeLaSemaine(semaine)) return;
    if (!mounted || lecture != _lecture) return;
    final couche = Overlay.maybeOf(context)?.context.findRenderObject();
    final carte = context.findRenderObject();
    if (couche is! RenderBox || carte is! RenderBox || !carte.hasSize) return;
    _origineFete = couche.globalToLocal(carte.localToGlobal(Offset(carte.size.width / 2, 0)));
    _fete.show();
    _confettis.play();
    _finDeFete?.cancel();
    _finDeFete = Timer(const Duration(seconds: 4), () {
      if (mounted && _fete.isShowing) _fete.hide();
    });
  }

  void _arreterLaFete() {
    _feteAVenir = false;
    _finDeFete?.cancel();
    _confettis.stop(clearAllParticles: true);
    if (_fete.isShowing) _fete.hide();
  }

  void _casSuivant() {
    final depuis = _affichees;
    setState(() => _casDeDemo = _casDeDemo + 1 >= pocHeuresDeDemo.length ? -1 : _casDeDemo + 1);
    _jouer(depuis: depuis, revelerMessage: false);
  }

  _Anneaux _peintre(PocPalierHeures palier) {
    final (realisees, validees) = _affichees;
    final reaction = _reaction.value;
    final enCours = reaction > 0 && reaction < 1;
    return _Anneaux(
      realisees: math.min(realisees / pocObjectifHeures, 1),
      validees: math.min(validees / pocObjectifHeures, 1),
      lueurRealisees: _bouge(_depart.$1, _arrivee.$1) ? _lueur(0, _finRealisees) : 0,
      lueurValidees: _bouge(_depart.$2, _arrivee.$2) ? _lueur(_debutValidees, 1) : 0,
      etincelles: enCours && (palier == PocPalierHeures.debut || palier == PocPalierHeures.effort)
          ? _phase(reaction, 0.7)
          : null,
      orbite: enCours && palier == PocPalierHeures.depasse ? reaction : null,
      onde: enCours && palier.objectifAtteint ? _phase(reaction, 0.75) : null,
    );
  }

  // La lueur au bout de l'anneau apparaît puis s'efface pendant qu'il avance.
  double _lueur(double debut, double fin) {
    final avancee = ((_remplissage.value - debut) / (fin - debut)).clamp(0.0, 1.0);
    return math.sin(avancee * math.pi);
  }

  @override
  Widget build(BuildContext context) {
    final palier = _palier;
    final sansAnimation = _sansAnimation;
    final couleurTexte = DsfrColorDecisions.textLabelGrey(context);
    final mentionStyle = DsfrTextStyle.bodyXs(
      color: DsfrColorDecisions.textMentionGrey(context),
    ).copyWith(height: 20 / 12);
    final anneaux = ExcludeSemantics(
      child: SizedBox.square(
        dimension: 72,
        child: AnimatedBuilder(
          animation: Listenable.merge([_remplissage, _reaction]),
          builder: (context, emoji) => CustomPaint(painter: _peintre(palier), child: emoji),
          child: Center(
            child: AnimatedSwitcher(
              duration: sansAnimation ? Duration.zero : _changement,
              reverseDuration: sansAnimation ? Duration.zero : _sortie,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: _transitionEmoji,
              child: _Geste(
                key: ValueKey(palier),
                reaction: _reaction,
                pose: (t) => _poseEmoji(palier, t),
                // Décoratif et dans les anneaux de 72 px : il garde sa taille quand le texte est agrandi.
                child: Text(palier.emoji, style: _styleEmoji(20), textScaler: TextScaler.noScaling),
              ),
            ),
          ),
        ),
      ),
    );
    final messages = AnimatedSwitcher(
      duration: sansAnimation ? Duration.zero : _changement,
      reverseDuration: sansAnimation ? Duration.zero : _sortie,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: _empilerMessages,
      transitionBuilder: _transitionMessage,
      child: _MessageStable(key: ValueKey(palier), palier: palier, reaction: _reaction, couleur: couleurTexte),
    );
    final message = AnimatedBuilder(
      animation: _remplissage,
      builder: (context, child) {
        final apparition = _revelerMessage ? _apparitionMessage.transform(_remplissage.value) : 1.0;
        return Opacity(
          opacity: apparition,
          alwaysIncludeSemantics: true,
          child: Transform.translate(offset: Offset(0, 6 * (1 - apparition)), child: child),
        );
      },
      // Un message plus long ou plus court (sur 2 lignes, par exemple) change la hauteur de la carte en douceur.
      // AnimatedSize ne supporte pas une durée nulle : sans animation, la hauteur change d'un coup.
      child: sansAnimation
          ? messages
          : AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topLeft,
              child: messages,
            ),
    );
    final lignes = AnimatedBuilder(
      animation: _remplissage,
      builder: (context, _) {
        final (realisees, validees) = _affichees;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LigneHeures(
              pastille: PocCompteurCouleurs.realisees,
              heures: realisees,
              singulier: 'réalisée',
              a11y: _a11yHeures(_realisees, 'réalisée'),
              couleurTexte: couleurTexte,
            ),
            const SizedBox(height: 2),
            _LigneHeures(
              pastille: PocCompteurCouleurs.validees,
              heures: validees,
              singulier: 'validée',
              a11y: _a11yHeures(_validees, 'validée'),
              couleurTexte: couleurTexte,
            ),
          ],
        );
      },
    );
    final chiffres = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        message,
        const SizedBox(height: 6),
        lignes,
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
    final contenu = Opacity(
      opacity: _pret ? 1 : 0,
      alwaysIncludeSemantics: true,
      child: A11yUtils.withTextScale(context)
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
            ),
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
    // Démo : un appui fait défiler les cas de la maquette, puis revient aux heures de la démo.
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

/// Garde le même message tant que le palier ne change pas. L'emoji est un widget glissé dans le texte : reconstruire
/// le message remettrait le texte en page, et l'agrandissement animé du message repartirait pour rien.
class _MessageStable extends StatefulWidget {
  const _MessageStable({super.key, required this.palier, required this.reaction, required this.couleur});

  final PocPalierHeures palier;
  final Animation<double> reaction;
  final Color couleur;

  @override
  State<_MessageStable> createState() => _MessageStableState();
}

class _MessageStableState extends State<_MessageStable> {
  late _Message _message = _construire();

  _Message _construire() => _Message(palier: widget.palier, reaction: widget.reaction, couleur: widget.couleur);

  @override
  void didUpdateWidget(covariant _MessageStable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.palier != widget.palier ||
        oldWidget.reaction != widget.reaction ||
        oldWidget.couleur != widget.couleur) {
      _message = _construire();
    }
  }

  @override
  Widget build(BuildContext context) => _message;
}

class _Message extends StatelessWidget {
  const _Message({required this.palier, required this.reaction, required this.couleur});

  final PocPalierHeures palier;
  final Animation<double> reaction;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    final style = DsfrTextStyle.bodyMdBold(color: couleur).copyWith(height: 24 / 16);
    final emoji = WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: _Geste(
        reaction: reaction,
        pose: (t) => _poseEmojiDuMessage(palier, t),
        // Le paragraphe agrandit déjà ce qu'il contient : pas une deuxième fois.
        child: Text(palier.emojiDuMessage, style: _styleEmoji(16), textScaler: TextScaler.noScaling),
      ),
    );
    // A11y 1.1 : l'emoji est décoratif.
    return Semantics(
      container: true,
      label: palier.message.removeEmojisForScreenReaders(),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: style,
          children: palier.emojiAvant
              ? [emoji, TextSpan(text: '\u00A0${palier.texte}')]
              : [TextSpan(text: '${palier.texte}\u00A0'), emoji],
        ),
      ),
    );
  }
}

class _LigneHeures extends StatelessWidget {
  const _LigneHeures({
    required this.pastille,
    required this.heures,
    required this.singulier,
    required this.a11y,
    required this.couleurTexte,
  });

  final Color pastille;
  final double heures;
  final String singulier;
  final String a11y;
  final Color couleurTexte;

  @override
  Widget build(BuildContext context) {
    // A11y : une seule annonce par ligne, avec les heures finales (ex. « 10 heures réalisées »).
    return Semantics(
      container: true,
      label: a11y,
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: pastille, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            _heures(heures),
            style: DsfrTextStyle.bodyMdBold(color: couleurTexte).copyWith(
              height: 24 / 16,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 6),
          // Le mot rapetisse si besoin plutôt que d'être coupé.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                _libelle(heures, singulier),
                style: DsfrTextStyle.bodyMd(color: couleurTexte).copyWith(height: 24 / 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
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
_Pose _poseEmoji(PocPalierHeures palier, double t) {
  if (t <= 0 || t >= 1) return const _Pose();
  switch (palier) {
    case PocPalierHeures.aucune:
      // 😶 hésite, puis se penche vers le jeune.
      return _Pose(
        dx: _etapes(t, const [(0, 0), (.15, -2), (.35, 2), (.5, -1), (.75, 0)]),
        degres: _etapes(t, const [(0, 0), (.15, -8), (.35, 8), (.5, -4), (.75, 0)]),
        echelleX: _etapes(t, const [(0, 1), (.5, 1), (.75, 1.15), (1, 1)]),
        echelleY: _etapes(t, const [(0, 1), (.5, 1), (.75, 1.15), (1, 1)]),
      );
    case PocPalierHeures.debut:
      // 🙂 hoche la tête.
      final u = t / .7;
      if (u >= 1) return const _Pose();
      return _Pose(dy: _etapes(u, const [(0, 0), (.25, 3), (.5, 0), (.75, 2), (1, 0)]));
    case PocPalierHeures.effort:
      // 😊 sautille.
      final u = t / .7;
      if (u >= 1) return const _Pose();
      return _Pose(
        dy: _etapes(u, const [(0, 0), (.35, -8), (.62, 0), (.82, -2), (1, 0)]),
        echelleX: _etapes(u, const [(0, 1), (.35, .94), (.62, 1.12), (.82, 1), (1, 1)]),
        echelleY: _etapes(u, const [(0, 1), (.35, 1.08), (.62, .88), (.82, 1), (1, 1)]),
      );
    case PocPalierHeures.objectif:
    case PocPalierHeures.depasse:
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
_Pose _poseEmojiDuMessage(PocPalierHeures palier, double t) {
  if (t <= 0 || t >= 1) return const _Pose();
  switch (palier) {
    case PocPalierHeures.aucune:
      // 🚀 décolle, puis revient par en bas.
      return _Pose(
        dx: _etapes(t, const [(0, 0), (.2, -1), (.5, 8), (.501, -8), (1, 0)]),
        dy: _etapes(t, const [(0, 0), (.2, 1), (.5, -9), (.501, 9), (1, 0)]),
        opacite: _etapes(t, const [(0, 1), (.2, 1), (.5, 0), (.501, 0), (1, 1)]),
      );
    case PocPalierHeures.debut:
      // 💪 se contracte deux fois.
      final u = t / .8;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(
        _etapes(u, const [(0, 1), (.3, 1.25), (.55, 1), (.75, 1.15), (1, 1)]),
        degres: _etapes(u, const [(0, 0), (.3, -18), (.55, 0), (.75, -12), (1, 0)]),
      );
    case PocPalierHeures.effort:
      // 🌟 scintille.
      final u = t / .9;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(
        _etapes(u, const [(0, 1), (.5, 1.4), (1, 1)]),
        degres: _etapes(u, const [(0, 0), (.5, 25), (1, 0)]),
      );
    case PocPalierHeures.objectif:
      // 🎉 éclate.
      final u = t / .8;
      if (u >= 1) return const _Pose();
      return _Pose.echelle(
        _etapes(u, const [(0, 1), (.35, 1.5), (.7, .95), (1, 1)]),
        degres: _etapes(u, const [(0, 0), (.35, -15), (.7, 8), (1, 0)]),
      );
    case PocPalierHeures.depasse:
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

double _entre(double depart, double arrivee, double avancee) => depart + (arrivee - depart) * avancee;

// Un anneau qui ne change pas (déjà plein, par exemple) n'a pas de lueur.
bool _bouge(double depart, double arrivee) {
  return math.min(depart, pocObjectifHeures.toDouble()) != math.min(arrivee, pocObjectifHeures.toDouble());
}

double? _phase(double reaction, double part) => reaction < part ? reaction / part : null;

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
      PocCompteurCouleurs.realisees,
      echelle,
      lueurRealisees,
    );
    _anneau(canvas, centre, _rayonValidees * echelle, validees, PocCompteurCouleurs.validees, echelle, lueurValidees);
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
    canvas.drawCircle(centre, rayon, pinceau..color = PocCompteurCouleurs.piste);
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
      ..color = PocCompteurCouleurs.realisees.withValues(alpha: opacite);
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
            ..color = (jaune ? DsfrColors.yellowTournesol850Hover : PocCompteurCouleurs.validees).withValues(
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
        ..color = PocCompteurCouleurs.validees.withValues(alpha: 0.6 * (1 - t)),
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
