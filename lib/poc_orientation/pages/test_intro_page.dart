import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/pages/chercher_metier_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/recherche_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/pages/test_duel_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/riasec.dart';
import 'package:pass_emploi_app/poc_orientation/tu_preferes.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';

/// « Avant de commencer » (maquette B-Avant) : ce que le jeune va faire, combien de temps, ce qu'il y gagne.
class TestIntroPage extends StatefulWidget {
  const TestIntroPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: routeTestIntro),
      builder: (_) => const TestIntroPage(),
    );
  }

  @override
  State<TestIntroPage> createState() => _TestIntroPageState();
}

class _TestIntroPageState extends State<TestIntroPage> {
  @override
  void initState() {
    super.initState();
    chargerMesPistes(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = StoreProvider.of<AppState>(context).state;
    final demo = state.demoState;
    return ParcoursScaffold(
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(right: -76, top: -126, child: FormeDeco(largeur: 200, hauteur: 200, couleur: vert1j1s)),
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EnteteParcours(onRetour: () => Navigator.pop(context)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AutoFocusA11y(
                        child: PocTitreSurligne(
                          debut: ParcoursMetiersTextes.introDebut,
                          surligne: ParcoursMetiersTextes.introSurligne,
                          fontSize: 32,
                          lineHeight: 40,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          PastilleParcours(icone: DsfrIcons.developmentCursorLine, label: ParcoursMetiersTextes.introChoix),
                          PastilleParcours(icone: DsfrIcons.systemTimeLine, label: ParcoursMetiersTextes.introDuree),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const EtapesNumerotees(ParcoursMetiersTextes.introEtapes),
                      const SizedBox(height: 24),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Text(
                          state.hasChat() ? ParcoursMetiersTextes.introNote : ParcoursMetiersTextes.introNoteSansConseiller,
                          style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textMentionGrey(context))
                              .copyWith(height: 24 / 14),
                        ),
                      ),
                      SizedBox(
                        height: 110,
                        width: double.infinity,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: const [
                            Positioned(left: 0, top: 48, child: PocDecoImage(PocDeco.points)),
                            Positioned(
                              right: -88,
                              top: 4,
                              child: FormeDeco(largeur: 140, hauteur: 132, couleur: rose1j1s),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bas: BlocBas(
        filet: false,
        children: [
          DsfrButton(
            label: ParcoursMetiersTextes.introCommencer,
            icon: DsfrIcons.systemArrowRightLine,
            iconLocation: DsfrButtonIconLocation.right,
            variant: DsfrButtonVariant.primary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.push(context, TestDuelPage.route(TestTuPreferes.nouveau())),
          ),
          DsfrButton(
            label: ParcoursMetiersTextes.introMetierEnTete,
            variant: DsfrButtonVariant.tertiaryWithoutBorder,
            size: DsfrComponentSize.md,
            onPressed: () => Navigator.push(context, ChercherMetierPage.route()),
          ),
          if (demo)
            DsfrButton(
              label: ParcoursMetiersTextes.demoResultatDePaul,
              variant: DsfrButtonVariant.tertiaryWithoutBorder,
              size: DsfrComponentSize.sm,
              onPressed: () => voirLeResultatDePaul(context),
            ),
        ],
      ),
    );
  }
}

// Mode démo : le résultat de Paul (Social 10, Entreprenant 7…), comme s'il venait de faire ses 24 choix.
void voirLeResultatDePaul(BuildContext context) {
  MesPistes.instance.enregistrerTest(null);
  MesPistes.instance.enregistrerProfilRiasec(notesDePaul);
  Navigator.push(context, RechercheMetiersPage.route());
}
