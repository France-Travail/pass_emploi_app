import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_actions.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/context_extensions.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/dsfr/emoji_tile.dart';

const double _maxContentWidth = 480;

/// Écrans B1 à B4 de la maquette : ce que l'app apporte, après la photo d'accueil et avant « Tu commences comment ? ».
class PocBeneficesScreen extends StatefulWidget {
  const PocBeneficesScreen({super.key});

  @override
  State<PocBeneficesScreen> createState() => _PocBeneficesScreenState();
}

class _PocBeneficesScreenState extends State<PocBeneficesScreen> {
  static const _nombreDePages = 4;

  final _pageController = PageController();
  final _titreKeys = List.generate(_nombreDePages, (_) => GlobalKey());
  int _pageCourante = 0;

  @override
  void initState() {
    super.initState();
    _suivreEcran(0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool get _dernierePage => _pageCourante == _nombreDePages - 1;

  void _continuer() {
    if (_dernierePage) {
      _terminer();
    } else {
      _pageController.nextPage(duration: AnimationDurations.medium, curve: Curves.fastEaseInToSlowEaseOut);
    }
  }

  void _terminer() => context.dispatch(FirstLaunchOnboardingFinishAction());

  void _suivreEcran(int page) {
    PassEmploiMatomoTracker.instance.trackScreen('onboarding/first-launch/benefice-${page + 1}');
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Benefice1(titreKey: _titreKeys[0]),
      _Benefice2(titreKey: _titreKeys[1]),
      _Benefice3(titreKey: _titreKeys[2]),
      _Benefice4(titreKey: _titreKeys[3]),
    ];
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (page) {
                setState(() => _pageCourante = page);
                _suivreEcran(page);
                // A11y 10.2 : le lecteur d'écran passe au titre de la nouvelle page.
                _titreKeys[page].requestFocusDelayed(duration: AnimationDurations.verySlow);
              },
              children: pages,
            ),
          ),
          SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        label: PocOnboardingTextes.pageA11y(_pageCourante + 1, _nombreDePages),
                        excludeSemantics: true,
                        child: PocIndicateurPages(pageCourante: _pageCourante, nombreDePages: _nombreDePages),
                      ),
                      const SizedBox(height: 12),
                      DsfrButton(
                        label: Strings.continueLabel,
                        variant: DsfrButtonVariant.primary,
                        size: DsfrComponentSize.lg,
                        onPressed: _continuer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une page de présentation : en-tête « 1jeune1solution », titre surligné, illustration, description. Plus de
/// « Passer » depuis la maquette du 08/12/2026 : le jeune voit les 4 pages.
class _PageBenefice extends StatelessWidget {
  const _PageBenefice({
    required this.titreKey,
    required this.formeHautDroite,
    required this.titreDebut,
    required this.titreSurligne,
    required this.illustration,
    required this.description,
    this.descriptionSousLeTitre = false,
    this.focusALOuverture = false,
  });

  final GlobalKey titreKey;
  final PocDeco formeHautDroite;
  final String titreDebut;
  final String titreSurligne;
  final Widget illustration;
  final String description;

  /// Maquette B4 du 08/12/2026 : la description suit le titre, au-dessus de l'illustration.
  final bool descriptionSousLeTitre;

  /// A11y : seule la 1re page prend le focus à l'ouverture ; les suivantes le reçoivent au changement de page.
  final bool focusALOuverture;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        PocFormeHautDroite(formeHautDroite),
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                    child: Text(
                      PocOnboardingTextes.marque,
                      textAlign: TextAlign.center,
                      style: DsfrTextStyle.headline2(color: DsfrColorDecisions.textTitleGrey(context))
                          .copyWith(height: 36 / 28),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          clipBehavior: Clip.none,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: constraints.maxHeight),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AutoFocusA11y(
                                    enabled: focusALOuverture,
                                    child: PocTitreSurligne(
                                      titleKey: titreKey,
                                      debut: titreDebut,
                                      surligne: titreSurligne,
                                    ),
                                  ),
                                  if (descriptionSousLeTitre) ...[
                                    const SizedBox(height: 10),
                                    _Description(description),
                                  ],
                                  const SizedBox(height: 20),
                                  illustration,
                                  // Place des points et de la vague, sous l'illustration.
                                  const SizedBox(height: 56),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (!descriptionSousLeTitre)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: _Description(description),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Description extends StatelessWidget {
  const _Description(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 16),
    );
  }
}

class _Benefice1 extends StatelessWidget {
  const _Benefice1({required this.titreKey});

  final GlobalKey titreKey;

  @override
  Widget build(BuildContext context) {
    return _PageBenefice(
      titreKey: titreKey,
      focusALOuverture: true,
      formeHautDroite: PocDeco.formeVerteGrande,
      titreDebut: PocOnboardingTextes.benefice1Debut,
      titreSurligne: PocOnboardingTextes.benefice1Surligne,
      description: PocOnboardingTextes.benefice1Description,
      illustration: PocIllustrationDecoree(
        formePetite: PocDeco.formeRosePetite,
        illustration: PocCartesSuggestions(
          suggestions: [
            PocSuggestionIllustree('🚗', DsfrColors.yellowTournesol975, PocOnboardingTextes.benefice1Carte1),
            PocSuggestionIllustree('🔎', DsfrColors.info950, PocOnboardingTextes.benefice1Carte2),
            PocSuggestionIllustree('📝', DsfrColors.greenEmeraude975, PocOnboardingTextes.benefice1Carte3),
          ],
        ),
      ),
    );
  }
}

class _Benefice2 extends StatelessWidget {
  const _Benefice2({required this.titreKey});

  final GlobalKey titreKey;

  @override
  Widget build(BuildContext context) {
    return _PageBenefice(
      titreKey: titreKey,
      formeHautDroite: PocDeco.formeRoseGrande,
      titreDebut: PocOnboardingTextes.benefice2Debut,
      titreSurligne: PocOnboardingTextes.benefice2Surligne,
      description: PocOnboardingTextes.benefice2Description,
      illustration: const PocIllustrationDecoree(
        formePetite: PocDeco.formeVertePetite,
        illustration: ExcludeSemantics(
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _TuileAide(
                      emoji: '🏠',
                      libelle: PocOnboardingTextes.benefice2Logement,
                      couleur: DsfrColors.greenBourgeon950,
                      angleDegres: 2,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _TuileAide(
                      emoji: '🚗',
                      libelle: PocOnboardingTextes.benefice2Mobilite,
                      couleur: DsfrColors.purpleGlycine950,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _TuileAide(
                      emoji: '🩺',
                      libelle: PocOnboardingTextes.benefice2Sante,
                      couleur: DsfrColors.purpleGlycine975,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _TuileAide(
                      emoji: '🍽️',
                      libelle: PocOnboardingTextes.benefice2Repas,
                      couleur: DsfrColors.greenBourgeon975,
                      angleDegres: -2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TuileAide extends StatelessWidget {
  const _TuileAide({required this.emoji, required this.libelle, required this.couleur, this.angleDegres = 0});

  final String emoji;
  final String libelle;
  final Color couleur;
  final double angleDegres;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleDegres * math.pi / 180,
      child: DecoratedBox(
        decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 30, height: 36 / 30)),
              const SizedBox(height: 6),
              Text(
                libelle,
                style: DsfrTextStyle.bodyMdBold(color: DsfrColors.grey50).copyWith(height: 24 / 16),
              ),
              const SizedBox(height: 6),
              DecoratedBox(
                decoration: BoxDecoration(color: DsfrColors.grey1000, borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Text(
                    PocOnboardingTextes.benefice2AidesDispo,
                    style: DsfrTextStyle.bodyXsMedium(color: DsfrColors.blueFranceSun113).copyWith(height: 18 / 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Benefice3 extends StatelessWidget {
  const _Benefice3({required this.titreKey});

  final GlobalKey titreKey;

  @override
  Widget build(BuildContext context) {
    return _PageBenefice(
      titreKey: titreKey,
      formeHautDroite: PocDeco.formeVerteGrande,
      titreDebut: PocOnboardingTextes.benefice3Debut,
      titreSurligne: PocOnboardingTextes.benefice3Surligne,
      description: PocOnboardingTextes.benefice3Description,
      illustration: const PocIllustrationDecoree(
        formePetite: PocDeco.formeRosePetite,
        avecHachures: false,
        avecVague: false,
        illustration: ExcludeSemantics(child: _MiniCarte()),
      ),
    );
  }
}

/// Mini-carte de la maquette : rues blanches sur fond bourgeon 975, zone de recherche, « Toi » et 3 épingles.
class _MiniCarte extends StatelessWidget {
  const _MiniCarte();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: DsfrColors.greenBourgeon975,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [PocOmbre.carte],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // La maquette fait 342 px de large : les positions suivent la largeur réelle.
          final echelle = constraints.maxWidth / 342;
          double x(double valeur) => valeur * echelle;
          final blanc = DsfrColors.grey1000;
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: x(-20),
                top: 120,
                child: Container(width: x(400), height: 14, color: blanc),
              ),
              Positioned(
                left: x(150),
                top: -20,
                child: Container(width: 14, height: 280, color: blanc),
              ),
              Positioned(
                left: x(-21.66),
                top: 40,
                child: SizedBox(
                  width: x(412.485),
                  height: 95.148,
                  child: Center(
                    child: Transform.rotate(
                      angle: 12 * math.pi / 180,
                      child: Container(width: x(420), height: 8, color: blanc),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: x(240),
                top: 0,
                child: Container(width: 8, height: 260, color: blanc),
              ),
              Positioned(
                left: x(102),
                top: 72,
                child: Image.asset('assets/poc_onboarding/carte_zone_recherche.png', width: 110, height: 110),
              ),
              Positioned(left: x(148), top: 118, child: const PocDecoImage(PocDeco.position)),
              Positioned(
                left: x(143),
                top: 140,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DsfrColors.blueFranceSun113,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    child: Text(
                      PocOnboardingTextes.benefice3Toi,
                      style: DsfrTextStyle.bodyXsBold(color: DsfrColors.grey1000).copyWith(height: 18 / 12),
                    ),
                  ),
                ),
              ),
              Positioned(left: x(14), top: 14, child: const _Epingle('💼', PocOnboardingTextes.benefice3Cdi)),
              Positioned(
                left: x(159),
                top: 62,
                child: const _Epingle('🤝', PocOnboardingTextes.benefice3Alternance),
              ),
              Positioned(left: x(24), top: 170, child: const _Epingle('📅', PocOnboardingTextes.benefice3Salon)),
            ],
          );
        },
      ),
    );
  }
}

class _Epingle extends StatelessWidget {
  const _Epingle(this.emoji, this.libelle);

  final String emoji;
  final String libelle;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColors.grey1000,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [PocOmbre.carte],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmojiTile(
              emoji: emoji,
              backgroundColor: DsfrColors.purpleGlycine950,
              size: 28,
              emojiSize: 14,
              borderRadius: 14,
            ),
            const SizedBox(width: 6),
            Text(
              libelle,
              style: DsfrTextStyle.bodySmBold(color: DsfrColors.grey50).copyWith(height: 20 / 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefice4 extends StatelessWidget {
  const _Benefice4({required this.titreKey});

  final GlobalKey titreKey;

  @override
  Widget build(BuildContext context) {
    return _PageBenefice(
      titreKey: titreKey,
      formeHautDroite: PocDeco.formeRoseGrande,
      titreDebut: PocOnboardingTextes.benefice4Debut,
      titreSurligne: PocOnboardingTextes.benefice4Surligne,
      description: PocOnboardingTextes.benefice4Description,
      descriptionSousLeTitre: true,
      illustration: const PocIllustrationDecoree(
        formePetite: PocDeco.formeVertePetite,
        illustration: ExcludeSemantics(child: _Conversation()),
      ),
    );
  }
}

/// Conversation de la maquette : la conseillère, sa bulle, la réponse du jeune et le rendez-vous ajouté à l'agenda.
class _Conversation extends StatelessWidget {
  const _Conversation();

  @override
  Widget build(BuildContext context) {
    final texte = DsfrTextStyle.bodySm(color: DsfrColors.grey50).copyWith(height: 20 / 14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            EmojiTile(
              emoji: '👩🏽‍💼',
              backgroundColor: DsfrColors.purpleGlycine950,
              size: 36,
              emojiSize: 18,
              borderRadius: 18,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                PocOnboardingTextes.benefice4Conseillere,
                style: DsfrTextStyle.bodySmBold(color: DsfrColors.grey50).copyWith(height: 20 / 14),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: DsfrColors.grey1000,
              border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              boxShadow: const [PocOmbre.carte],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: SizedBox(width: 220, child: Text(PocOnboardingTextes.benefice4MessageConseillere, style: texte)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: DsfrColors.blueFranceSun113,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(
                PocOnboardingTextes.benefice4MessageJeune,
                style: DsfrTextStyle.bodySm(color: DsfrColors.grey1000).copyWith(height: 20 / 14),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: Transform.rotate(
            angle: 1.5 * math.pi / 180,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: DsfrColors.greenBourgeon950,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('📅', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          PocOnboardingTextes.benefice4RendezVous,
                          style: DsfrTextStyle.bodySmBold(color: DsfrColors.grey50).copyWith(height: 20 / 14),
                        ),
                        Text(
                          PocOnboardingTextes.benefice4RendezVousAjoute,
                          style: DsfrTextStyle.bodyXs(color: DsfrColors.grey200).copyWith(height: 18 / 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
