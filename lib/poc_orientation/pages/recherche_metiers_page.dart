import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/poc_orientation/pages/resultat_metiers_page.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:pass_emploi_app/poc_orientation/rome_api_client.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/faits_metier.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/metiers_widgets.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

/// « On cherche pour toi » (maquette B-Recherche) : les métiers de ROME passés en revue, le temps de charger ce qu'il
/// faut pour montrer le résultat d'un coup.
class RechercheMetiersPage extends StatefulWidget {
  const RechercheMetiersPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(
      settings: const RouteSettings(name: routeTestRecherche),
      builder: (_) => const RechercheMetiersPage(),
    );
  }

  @override
  State<RechercheMetiersPage> createState() => _RechercheMetiersPageState();
}

class _RechercheMetiersPageState extends State<RechercheMetiersPage> with SingleTickerProviderStateMixin {
  // Les 1 923 métiers du référentiel, avant que la liste arrive.
  static const _metiersDeRome = 1923;

  late final AnimationController _animation;
  int _nombre = _metiersDeRome;
  String? _ville;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
    WidgetsBinding.instance.addPostFrameCallback((_) => _chercher());
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  Future<void> _chercher() async {
    if (!mounted) return;
    final state = StoreProvider.of<AppState>(context, listen: false).state;
    if (MediaQuery.disableAnimationsOf(context)) _animation.duration = const Duration(milliseconds: 600);
    final donnees = Future.wait([
      RomeApiClient.instance.metiersAvecRiasec().then((metiers) {
        if (mounted && metiers.isNotEmpty) setState(() => _nombre = metiers.length);
      }),
      chargerMarche(state).then((marche) {
        if (mounted) setState(() => _ville = marche?.ville);
      }),
    ]);
    try {
      await Future.wait([_animation.forward().orCancel, donnees]);
    } catch (_) {
      // Sans réseau, l'écran des résultats propose de réessayer.
    }
    if (!mounted) return;
    Navigator.pushReplacement(context, ResultatMetiersPage.route());
  }

  @override
  Widget build(BuildContext context) {
    final etapes = ParcoursMetiersTextes.rechercheEtapes(_ville);
    return ParcoursScaffold(
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(right: -64, top: -14, child: FormeDeco(largeur: 180, hauteur: 160, couleur: rose1j1s)),
          const Positioned(left: -80, bottom: -70, child: FormeDeco(largeur: 200, hauteur: 190, couleur: vert1j1s)),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 120, 24, 24),
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                final avancee = Curves.easeOut.transform(_animation.value);
                final faites = (_animation.value * (etapes.length + 0.6)).floor();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BadgeParcours(ParcoursMetiersTextes.rechercheBadge, style: StyleBadge.recherche),
                    const SizedBox(height: DsfrSpacings.s2w),
                    Semantics(
                      headingLevel: 1,
                      label: '${nombreFrancais(_nombre)} ${ParcoursMetiersTextes.rechercheTitreDebut}'
                          '${ParcoursMetiersTextes.rechercheTitreSurligne}',
                      excludeSemantics: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nombreFrancais((_nombre * avancee).round()),
                            style: DsfrTextStyle.displayXl(
                              color: DsfrColorDecisions.textActionHighBlueFrance(context),
                            ).copyWith(height: 80 / 72),
                          ),
                          const PocTitreSurligne(
                            debut: ParcoursMetiersTextes.rechercheTitreDebut,
                            surligne: ParcoursMetiersTextes.rechercheTitreSurligne,
                            fontSize: 28,
                            lineHeight: 36,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ParcoursMetiersTextes.rechercheTexte,
                      style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textDefaultGrey(context))
                          .copyWith(height: 28 / 18),
                    ),
                    const SizedBox(height: 20),
                    Semantics(
                      label: ParcoursMetiersTextes.rechercheEnCours,
                      liveRegion: true,
                      child: BarreProgression(avancee),
                    ),
                    const SizedBox(height: 20),
                    for (final (index, etape) in etapes.indexed)
                      _EtapeDeRecherche(
                        texte: etape,
                        etat: index < faites
                            ? _Etat.faite
                            : index == faites
                            ? _Etat.enCours
                            : _Etat.aVenir,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

enum _Etat { faite, enCours, aVenir }

class _EtapeDeRecherche extends StatelessWidget {
  const _EtapeDeRecherche({required this.texte, required this.etat});

  final String texte;
  final _Etat etat;

  @override
  Widget build(BuildContext context) {
    final rond = switch (etat) {
      _Etat.faite => Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: vert1j1s),
        child: const Icon(DsfrIcons.systemCheckLine, size: 14, color: DsfrColors.grey50),
      ),
      _Etat.enCours => CustomPaint(size: const Size(24, 24), painter: _RondEnTirets(DsfrColorDecisions.textActionHighBlueFrance(context))),
      _Etat.aVenir => Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: DsfrColorDecisions.borderDefaultGrey(context), width: 2),
        ),
      ),
    };
    final style = switch (etat) {
      _Etat.faite => DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)),
      _Etat.enCours => DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)),
      _Etat.aVenir => DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textMentionGrey(context)),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          ExcludeSemantics(child: rond),
          const SizedBox(width: 12),
          Expanded(child: Text(texte, style: style.copyWith(height: 24 / 16))),
        ],
      ),
    );
  }
}

class _RondEnTirets extends CustomPainter {
  const _RondEnTirets(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final pinceau = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final cercle = Rect.fromLTWH(1.25, 1.25, size.width - 2.5, size.height - 2.5);
    const tirets = 8;
    const angle = 2 * 3.141592653589793 / tirets;
    for (var i = 0; i < tirets; i++) {
      canvas.drawArc(cercle, i * angle, angle * 0.55, false, pinceau);
    }
  }

  @override
  bool shouldRepaint(covariant _RondEnTirets oldDelegate) => oldDelegate.couleur != couleur;
}
