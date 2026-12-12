import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_marque.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

// POC « assistant IA » : la zone de saisie. Le jeune écrit sa demande, ou la dicte.

/// Dictée de la demande. Les tests la remplacent par une fausse.
abstract class PocAssistantDictee {
  static PocAssistantDictee Function() fabrique = PocAssistantDicteeTelephone.new;

  /// Rend faux si la dictée n'est pas disponible. [surTexte] reçoit ce qui a été compris jusque-là ; [surFin] est
  /// appelé quand l'écoute s'arrête d'elle-même.
  Future<bool> demarrer({required void Function(String texte) surTexte, required VoidCallback surFin});

  Future<void> arreter();
}

/// La reconnaissance vocale du téléphone, comme pour décrire une action.
class PocAssistantDicteeTelephone implements PocAssistantDictee {
  final SpeechToText _reconnaissance = SpeechToText();
  void Function(SpeechRecognitionError)? _erreurAvant;
  void Function(String)? _statutAvant;
  bool _enCours = false;

  @override
  Future<bool> demarrer({required void Function(String texte) surTexte, required VoidCallback surFin}) async {
    final disponible = await _reconnaissance.initialize();
    if (!disponible) return false;
    // Le téléphone ne garde que les rappels donnés à la première initialisation : on pose les nôtres le temps de
    // l'écoute, puis on remet ceux d'avant (champ « Décrire mon action »).
    _erreurAvant = _reconnaissance.errorListener;
    _statutAvant = _reconnaissance.statusListener;
    _enCours = true;
    void fin() {
      if (!_enCours) return;
      _remettreLesRappels();
      surFin();
    }

    _reconnaissance.errorListener = (_) => fin();
    _reconnaissance.statusListener = (statut) {
      if (statut == SpeechToText.doneStatus || statut == SpeechToText.notListeningStatus) fin();
    };
    await _reconnaissance.listen(
      onResult: (resultat) => surTexte(resultat.recognizedWords),
      listenOptions: SpeechListenOptions(localeId: 'fr_FR'),
    );
    return true;
  }

  @override
  Future<void> arreter() async {
    if (!_enCours) return;
    _remettreLesRappels();
    await _reconnaissance.stop();
  }

  void _remettreLesRappels() {
    _enCours = false;
    _reconnaissance.errorListener = _erreurAvant;
    _reconnaissance.statusListener = _statutAvant;
  }
}

class PocAssistantSaisie extends StatefulWidget {
  const PocAssistantSaisie({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onEnvoyer,
    this.enAttente = false,
    this.avecPhoto = false,
    this.onPhoto,
    this.enEntretien = false,
    this.avecMention = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function(String demande) onEnvoyer;

  /// L'assistant cherche déjà une réponse : une seconde demande attend.
  final bool enAttente;

  /// Essai « Albert » : le bouton qui envoie une photo du CV s'affiche à gauche du champ. Il est désactivé pendant
  /// que l'assistant cherche une réponse, et pendant une dictée.
  final bool avecPhoto;
  final VoidCallback? onPhoto;

  /// Essai « Albert » : le jeune répond au recruteur. Sa réponse peut tenir sur plusieurs lignes.
  final bool enEntretien;

  /// Lumo : « Lumo est une IA : il peut se tromper. Rien n'est gardé. », sous le champ. Absente tant que le bonjour
  /// est seul à l'écran : la note en tête du fil le dit déjà (maquette O2).
  final bool avecMention;

  @override
  State<PocAssistantSaisie> createState() => _PocAssistantSaisieState();
}

class _PocAssistantSaisieState extends State<PocAssistantSaisie> {
  late final PocAssistantDictee _dictee = PocAssistantDictee.fabrique();
  bool _ecoute = false;
  bool _dicteeIndisponible = false;
  String _avantDictee = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_surTexte);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_surTexte);
    if (_ecoute) _dictee.arreter();
    super.dispose();
  }

  void _surTexte() {
    if (mounted) setState(() {});
  }

  bool get _aDuTexte => widget.controller.text.trim().isNotEmpty;

  /// Lumo (maquette O2) : un seul bouton, à droite du champ. Le micro tant que le champ est vide ; « Envoyer » dès
  /// que le jeune a écrit ou dicté quelque chose ; « Arrêter la dictée » pendant qu'il parle.
  Widget _bouton() {
    if (_ecoute) {
      return PocBoutonIcone(
        icone: DsfrIcons.mediaStopCircleFill,
        libelle: PocAssistantTextes.arreterDictee,
        onPressed: _arreterDictee,
      );
    }
    if (_aDuTexte) {
      return PocBoutonIcone(
        icone: DsfrIcons.businessSendPlaneFill,
        libelle: PocAssistantTextes.envoyer,
        onPressed: widget.enAttente ? null : _envoyer,
      );
    }
    return PocBoutonIcone(icone: DsfrIcons.mediaMicLine, libelle: PocAssistantTextes.dicter, onPressed: _dicter);
  }

  void _envoyer() {
    final demande = widget.controller.text.trim();
    if (demande.isEmpty || widget.enAttente) return;
    if (_ecoute) _arreterDictee();
    widget.controller.clear();
    widget.onEnvoyer(demande);
  }

  Future<void> _dicter() async {
    widget.focusNode.unfocus();
    setState(() => _dicteeIndisponible = false);
    _avantDictee = widget.controller.text.trim();
    bool disponible;
    try {
      disponible = await _dictee.demarrer(surTexte: _texteDicte, surFin: _finDictee);
    } catch (_) {
      disponible = false;
    }
    if (!mounted) return;
    if (!disponible) {
      setState(() => _dicteeIndisponible = true);
      A11yUtils.announce(PocAssistantTextes.dicteeIndisponible);
      return;
    }
    setState(() => _ecoute = true);
    A11yUtils.announce(PocAssistantTextes.saisieEcoute);
  }

  // Ce qui était déjà écrit reste devant ce qui est dicté.
  void _texteDicte(String texte) {
    if (!mounted) return;
    final complet = [if (_avantDictee.isNotEmpty) _avantDictee, texte].join(' ');
    widget.controller.value = TextEditingValue(
      text: complet,
      selection: TextSelection.collapsed(offset: complet.length),
    );
  }

  void _finDictee() {
    if (mounted) setState(() => _ecoute = false);
  }

  void _arreterDictee() {
    _dictee.arreter();
    setState(() => _ecoute = false);
  }

  @override
  Widget build(BuildContext context) {
    final couleurLabel = DsfrColorDecisions.textLabelGrey(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        border: Border(top: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s1w, DsfrSpacings.s2w, DsfrSpacings.s3v),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (widget.avecPhoto) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: DsfrSpacings.s0v5),
                    child: PocBoutonIcone(
                      icone: DsfrIcons.businessAttachmentLine,
                      libelle: PocAssistantTextes.cvJoindre,
                      variante: PocBoutonIconeVariante.secondaire,
                      onPressed: widget.enAttente || _ecoute ? null : widget.onPhoto,
                    ),
                  ),
                  const SizedBox(width: DsfrSpacings.s1w),
                ],
                // A11y 9.1 : l'étiquette reste visible au-dessus du champ et lui sert de nom.
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _ecoute
                                    ? PocAssistantTextes.saisieEcoute
                                    : widget.enEntretien
                                    ? PocAssistantTextes.entretienLabel
                                    : PocAssistantTextes.saisieLabel,
                                style: DsfrTextStyle.bodyXs(color: couleurLabel),
                              ),
                            ),
                            if (_ecoute) ...[
                              const SizedBox(width: DsfrSpacings.s1w),
                              const _Onde(),
                            ],
                          ],
                        ),
                        const SizedBox(height: DsfrSpacings.s1v),
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => widget.focusNode.requestFocusWithA11y(),
                          // Une réponse au recruteur fait souvent plusieurs phrases : le champ grandit jusqu'à
                          // 4 lignes, et « Entrée » va à la ligne. Une demande à l'assistant tient sur une ligne.
                          child: widget.enEntretien
                              ? DsfrInputHeadless(
                                  key: const ValueKey('reponse-entretien'),
                                  controller: widget.controller,
                                  focusNode: widget.focusNode,
                                  placeholder: PocAssistantTextes.entretienPlaceholder,
                                  keyboardType: TextInputType.multiline,
                                  textCapitalization: TextCapitalization.sentences,
                                  minLines: 1,
                                  maxLines: 4,
                                )
                              : DsfrInputHeadless(
                                  key: const ValueKey('demande'),
                                  controller: widget.controller,
                                  focusNode: widget.focusNode,
                                  placeholder: PocAssistantTextes.saisiePlaceholder,
                                  keyboardType: TextInputType.text,
                                  textCapitalization: TextCapitalization.sentences,
                                  textInputAction: TextInputAction.send,
                                  onFieldSubmitted: (_) => _envoyer(),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: DsfrSpacings.s1w),
                // Le champ DSFR garde 2 px pour son contour de focus : le bouton s'aligne sur le trait du champ.
                Padding(
                  padding: const EdgeInsets.only(bottom: DsfrSpacings.s0v5),
                  child: _bouton(),
                ),
              ],
            ),
            if (_dicteeIndisponible) ...[
              const SizedBox(height: DsfrSpacings.s1v),
              Text(
                PocAssistantTextes.dicteeIndisponible,
                style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textDefaultError(context)),
              ),
            ],
            if (widget.avecMention) ...[
              const SizedBox(height: DsfrSpacings.s1w),
              Text(
                PocAssistantTextes.saisieMention,
                textAlign: TextAlign.center,
                style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Cinq barres qui bougent pendant l'écoute.
class _Onde extends StatefulWidget {
  const _Onde();

  @override
  State<_Onde> createState() => _OndeState();
}

class _OndeState extends State<_Onde> with SingleTickerProviderStateMixin {
  static const _hauteur = 16.0;

  late final AnimationController _animation = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A11y : barres fixes quand le jeune a demandé moins d'animations.
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textActionHighBlueFrance(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: _hauteur,
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              for (var barre = 0; barre < 5; barre++)
                DecoratedBox(
                  decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(2)),
                  child: SizedBox(width: 3, height: _hauteur * _taille((_animation.value - barre * 0.15) % 1)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Chaque barre monte puis redescend, l'une après l'autre.
  double _taille(double phase) => 0.3 + 0.7 * (1 - (2 * phase - 1).abs());
}
