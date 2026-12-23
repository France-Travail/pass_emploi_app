import 'dart:async';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/presentation/comptage_des_heures_card_view_model.dart' show objectifHeures;
import 'package:pass_emploi_app/presentation/compteur_anneaux_view_model.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';

part 'compteur_animations.dart';
part 'compteur_peintre.dart';

abstract final class _CompteurCouleurs {
  // DSFR Chart, couleurs catégorielles de la maquette : 6 (réalisées) et 4 thème sombre (validées).
  static const realisees = Color(0xFFB478F1);
  static const validees = Color(0xFF00828A);
  // DSFR $grey-925 : partie non remplie des anneaux.
  static const piste = Color(0xFFE5E5E5);
}

TextStyle _styleEmoji(double taille) => TextStyle(
  fontSize: taille,
  height: 1,
  fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? 'Apple Color Emoji' : null,
);

class CompteurAnneaux extends StatefulWidget {
  const CompteurAnneaux({
    super.key,
    required this.profil,
    required this.heuresRealisees,
    required this.heuresValidees,
    required this.mention,
    this.heuresEnCoursDeCalcul,
    this.modeDemo = false,
  });

  final String profil;
  final double heuresRealisees;
  final double heuresValidees;

  /// « Objectif 15h · Actualisé il y a 5 min ».
  final String mention;
  final String? heuresEnCoursDeCalcul;
  final bool modeDemo;

  @override
  State<CompteurAnneaux> createState() => _CompteurAnneauxState();
}

class _CompteurAnneauxState extends State<CompteurAnneaux> with TickerProviderStateMixin {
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

  late final CompteurAnneauxViewModel _vm = CompteurAnneauxViewModel(
    profil: widget.profil,
    modeDemo: widget.modeDemo,
    heures: (widget.heuresRealisees, widget.heuresValidees),
  );

  // Faux tant qu'on ne sait pas s'il faut animer (lecture du stockage) : la carte reste vide une image ou deux.
  bool _pret = false;
  (double, double) _depart = (0, 0);
  (double, double) _arrivee = (0, 0);
  bool _revelerMessage = false;
  // Change à chaque lecture : une réaction ou une fête d'avant ne part plus.
  int _lecture = 0;

  (double, double) get _affichees => !_pret
      ? _vm.heures
      : (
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
  void didUpdateWidget(covariant CompteurAnneaux oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_vm.actualiser((widget.heuresRealisees, widget.heuresValidees)) || !_pret) return;
    _jouer(depuis: _affichees, revelerMessage: false);
  }

  @override
  void dispose() {
    _vm.session.fermer();
    _finDeFete?.cancel();
    _avanceeRealisees.dispose();
    _avanceeValidees.dispose();
    _remplissage.dispose();
    _reaction.dispose();
    _confettis.dispose();
    super.dispose();
  }

  Future<void> _demarrer() async {
    if (!mounted) return;
    final dejaVu = await _vm.session.ouvrir(_vm.heures);
    if (!mounted) return;
    if (dejaVu == _vm.heures) return _afficherSansAnimation();
    _jouer(depuis: dejaVu ?? (0, 0), revelerMessage: dejaVu == null);
  }

  void _jouer({required (double, double) depuis, required bool revelerMessage}) {
    if (_sansAnimation) return _afficherSansAnimation();
    final lecture = ++_lecture;
    _arreterLaFete();
    setState(() {
      _pret = true;
      _depart = depuis;
      _arrivee = _vm.heures;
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
      _arrivee = _vm.heures;
      _depart = _arrivee;
      _revelerMessage = false;
    });
    _remplissage.value = 1;
    _reaction.value = 0;
  }

  void _reagir() {
    if (_sansAnimation) return;
    final atteint = _vm.palier.objectifAtteint;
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
    if (!await _vm.session.premiereFeteDeLaSemaine()) return;
    if (!mounted || lecture != _lecture || _sansAnimation) return;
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
    _vm.suivant();
    _jouer(depuis: depuis, revelerMessage: false);
  }

  _Anneaux _peintre(PalierHeures palier) {
    final (realisees, validees) = _affichees;
    final reaction = _reaction.value;
    final enCours = reaction > 0 && reaction < 1;
    return _Anneaux(
      realisees: math.min(realisees / objectifHeures, 1),
      validees: math.min(validees / objectifHeures, 1),
      lueurRealisees: _bouge(_depart.$1, _arrivee.$1) ? _lueur(0, _finRealisees) : 0,
      lueurValidees: _bouge(_depart.$2, _arrivee.$2) ? _lueur(_debutValidees, 1) : 0,
      etincelles: enCours && (palier == PalierHeures.debut || palier == PalierHeures.effort)
          ? _phase(reaction, 0.7)
          : null,
      orbite: enCours && palier == PalierHeures.depasse ? reaction : null,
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
    final palier = _vm.palier;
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
              pastille: _CompteurCouleurs.realisees,
              heures: realisees,
              ligne: _vm.realisees,
              couleurTexte: couleurTexte,
            ),
            const SizedBox(height: 2),
            _LigneHeures(
              pastille: _CompteurCouleurs.validees,
              heures: validees,
              ligne: _vm.validees,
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
              _CompteurCouleurs.realisees,
              _CompteurCouleurs.validees,
              DsfrColors.greenBourgeon925,
              DsfrColors.purpleGlycine850,
              DsfrColors.blueFranceSun113,
            ],
          ),
        ),
      ),
      child: Opacity(opacity: _pret || sansAnimation ? 1 : 0, alwaysIncludeSemantics: true, child: contenu),
    );
    if (!widget.modeDemo) return carte;
    // Démo : un appui fait défiler les cas de la maquette, puis revient aux heures de la démo.
    return Semantics(
      liveRegion: true,
      excludeSemantics: true,
      onTap: _casSuivant,
      label: _vm.annonceDemo(widget.mention, widget.heuresEnCoursDeCalcul),
      button: true,
      hint: Strings.compteurDemo,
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

  final PalierHeures palier;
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

  final PalierHeures palier;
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
      label: palier.texte,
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
    required this.ligne,
    required this.couleurTexte,
  });

  final Color pastille;
  final double heures;
  final LigneHeuresViewModel ligne;
  final Color couleurTexte;

  @override
  Widget build(BuildContext context) {
    // A11y : une seule annonce par ligne, avec les heures finales (ex. « 10 heures réalisées »).
    return Semantics(
      container: true,
      label: ligne.annonce,
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: pastille, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                ligne.chiffre(heures),
                style: DsfrTextStyle.bodyMdBold(color: couleurTexte).copyWith(
                  height: 24 / 16,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Text(
            ligne.libelle(heures),
            style: DsfrTextStyle.bodyMd(color: couleurTexte).copyWith(height: 24 / 16),
          ),
        ],
      ),
    );
  }
}

double _entre(double depart, double arrivee, double avancee) => depart + (arrivee - depart) * avancee;

// Un anneau qui ne change pas (déjà plein, par exemple) n'a pas de lueur.
bool _bouge(double depart, double arrivee) {
  return math.min(depart, objectifHeures.toDouble()) != math.min(arrivee, objectifHeures.toDouble());
}

double? _phase(double reaction, double part) => reaction < part ? reaction / part : null;
