import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/pages/onboarding_questionnaire/onboarding_questionnaire_emoji_illustration.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/recherche_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';

/// « Tu préfères… » (maquettes B-Choix) : 24 choix entre deux activités. Chaque réponse est gardée : le jeune reprend
/// où il en était. Après le 24e choix, on cherche ses métiers.
class TestDuelPage extends StatefulWidget {
  const TestDuelPage({super.key, required this.test});

  final TestTuPreferes test;

  static Route<void> route(TestTuPreferes test) {
    return MaterialPageRoute(
      settings: const RouteSettings(name: routeTestChoix),
      builder: (_) => TestDuelPage(test: test),
    );
  }

  @override
  State<TestDuelPage> createState() => _TestDuelPageState();
}

class _TestDuelPageState extends State<TestDuelPage> {
  // Le temps de voir le bouton coché avant de passer au choix suivant.
  static const _pause = Duration(milliseconds: 250);

  late TestTuPreferes _test = widget.test;
  ReponseDuel? _choisie;
  Timer? _suivant;

  // Le titre de chaque choix reçoit le focus du lecteur d'écran : il annonce « Étape 2 sur 24 ».
  int _cle = 0;

  @override
  void dispose() {
    _suivant?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duel = _test.duelEnCours;
    if (duel == null) return const SizedBox.shrink();
    final numero = _test.numeroDuChoix;
    final badge = switch (numero) {
      12 => ParcoursMetiersTextes.dejaLaMoitie,
      > TestTuPreferes.finDuPremierTemps => ParcoursMetiersTextes.onAffine,
      _ => null,
    };
    return PopScope(
      canPop: numero == 1,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _revenir();
      },
      child: ParcoursScaffold(
        entete: EnteteParcours(
          libelleRetour: numero == 1 ? ParcoursMetiersTextes.retour : ParcoursMetiersTextes.choixPrecedent,
          onRetour: numero == 1 ? () => Navigator.maybePop(context) : _revenir,
          droite: LienFermer(label: ParcoursMetiersTextes.quitter, onTap: () => quitterLeTest(context)),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s1w, DsfrSpacings.s2w, DsfrSpacings.s2w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AutoFocusA11y(
                key: ValueKey(_cle),
                child: DsfrStepper(
                  currentStep: numero,
                  stepsCount: TestTuPreferes.nombreDeChoix,
                  stepTitle: ParcoursMetiersTextes.tuPreferes,
                ),
              ),
              SizedBox(
                height: 56,
                child: badge == null
                    ? null
                    : Align(
                        alignment: Alignment.centerLeft,
                        child: BadgeParcours(badge, style: StyleBadge.recrute),
                      ),
              ),
              Semantics(
                container: true,
                explicitChildNodes: true,
                label: ParcoursMetiersTextes.tuPreferes,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Activite(
                      activite: duel.premiere,
                      reponse: ReponseDuel.premiere,
                      choisie: _choisie,
                      onChoisir: _repondre,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s1w),
                      child: ExcludeSemantics(
                        child: Text(
                          ParcoursMetiersTextes.ou,
                          textAlign: TextAlign.center,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context)),
                        ),
                      ),
                    ),
                    _Activite(
                      activite: duel.seconde,
                      reponse: ReponseDuel.seconde,
                      choisie: _choisie,
                      onChoisir: _repondre,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bas: BlocBas(
          filet: false,
          children: [
            DsfrButton(
              label: ParcoursMetiersTextes.aucunDesDeux,
              variant: DsfrButtonVariant.tertiaryWithoutBorder,
              size: DsfrComponentSize.md,
              onPressed: _choisie == null ? () => _repondre(ReponseDuel.aucune) : null,
            ),
          ],
        ),
      ),
    );
  }

  void _repondre(ReponseDuel reponse) {
    if (_choisie != null) return;
    setState(() => _choisie = reponse);
    final pause = MediaQuery.disableAnimationsOf(context) || reponse == ReponseDuel.aucune ? Duration.zero : _pause;
    _suivant = Timer(pause, () => _suivre(reponse));
  }

  void _suivre(ReponseDuel reponse) {
    if (!mounted) return;
    final test = _test.repondre(reponse);
    if (test.termine) {
      MesPistes.instance.enregistrerProfilRiasec(test.notesClassees());
      MesPistes.instance.enregistrerTest(null);
      Navigator.pushReplacement(context, RechercheMetiersPage.route());
      return;
    }
    MesPistes.instance.enregistrerTest(test);
    setState(() {
      _test = test;
      _choisie = null;
      _cle++;
    });
  }

  void _revenir() {
    _suivant?.cancel();
    if (!_test.commence) {
      Navigator.pop(context);
      return;
    }
    final test = _test.revenir();
    MesPistes.instance.enregistrerTest(test);
    setState(() {
      _test = test;
      _choisie = null;
      _cle++;
    });
  }
}

class _Activite extends StatelessWidget {
  const _Activite({required this.activite, required this.reponse, required this.choisie, required this.onChoisir});

  final ActiviteTest activite;
  final ReponseDuel reponse;
  final ReponseDuel? choisie;
  final ValueChanged<ReponseDuel> onChoisir;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 96),
      child: DsfrRadioRichButton<ReponseDuel>(
        // Une nouvelle activité est un nouveau bouton : rien ne reste coché d'un choix à l'autre.
        key: ValueKey(activite.code),
        title: activite.texte,
        value: reponse,
        groupValue: choisie,
        size: DsfrComponentSize.md,
        isExpanded: true,
        trailingIcon: OnboardingQuestionnaireEmojiIllustration(
          emoji: activite.emoji,
          backgroundColor: couleurDeFamille(activite.famille),
        ),
        onChanged: (valeur) {
          if (valeur != null) onChoisir(valeur);
        },
      ),
    );
  }
}
