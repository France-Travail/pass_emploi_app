import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pass_emploi_app/features/mode_demo/plan_action/mode_demo_plan_action.dart';
import 'package:pass_emploi_app/models/accompagnement.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/margins.dart';

/// POC : le bloc « Comment ça marche ? » de l'accueil (maquettes 420:2336 et 420:2515, 08/12/2026). Il reste affiché
/// jusqu'à la première coche d'une tâche du plan, ou jusqu'à ce que le jeune le ferme (✕) : dans les deux cas pour de
/// bon, même si la tâche est décochée ensuite (choix de Steph). Les comptes qui ne le voient plus sont gardés sur le
/// téléphone, par leur identifiant, jamais envoyé ailleurs. En démo, rien n'est écrit sur le téléphone et le bloc
/// revient à chaque entrée en démo.
class PocCommentCaMarche extends ChangeNotifier {
  PocCommentCaMarche._();

  static final instance = PocCommentCaMarche._();

  static const _prefixeCle = 'poc_accueil_comment_ca_marche_masque_';

  FlutterSecureStorage? _stockage;
  String? _jeune;
  bool _demo = false;
  bool _lu = false;
  bool _masque = false;

  void utiliser(FlutterSecureStorage stockage) => _stockage = stockage;

  /// Chaque entrée en démo le remontre.
  void demarrerDemo() {
    _demo = true;
    _jeune = null;
    _lu = true;
    _masque = false;
    notifyListeners();
  }

  /// À l'affichage de l'accueil : relit le téléphone quand le compte a changé.
  Future<void> ouvrirSession({required String? jeune, required bool demo}) async {
    if (demo) {
      if (!_demo) demarrerDemo();
      return;
    }
    if (jeune == null || (!_demo && _jeune == jeune)) return;
    _demo = false;
    _jeune = jeune;
    _lu = false;
    _masque = false;
    notifyListeners();
    String? garde;
    try {
      garde = await _stockage?.read(key: '$_prefixeCle$jeune');
    } catch (_) {
      // Stockage illisible : le bloc s'affiche.
    }
    if (_demo || _jeune != jeune) return;
    _lu = true;
    _masque = _masque || garde != null;
    notifyListeners();
  }

  /// Tant que le téléphone n'est pas lu, le bloc reste caché : il ne doit pas apparaître puis disparaître.
  bool get visible => _lu && !_masque;

  /// ✕ ou première coche.
  void masquer() {
    if (_masque) return;
    _masque = true;
    notifyListeners();
    final stockage = _stockage;
    final jeune = _jeune;
    if (_demo || stockage == null || jeune == null) return;
    unawaited(stockage.write(key: '$_prefixeCle$jeune', value: 'masque').catchError((Object _) {}));
  }

  @visibleForTesting
  void reinitialiser() {
    _stockage = null;
    _jeune = null;
    _demo = false;
    _lu = false;
    _masque = false;
  }
}

/// Cocher une tâche crée une démarche France Travail ou une action Mission Locale, visible du conseiller, sauf pour
/// l'invité, l'espace candidat et Avenir Pro (règle de l'API, `PlanAction.modeDeclaration`).
bool pocCocherPrevientLeConseiller(AppState state) {
  final user = state.user();
  if (user == null || user.loginMode.isInvite()) return false;
  return user.accompagnement != Accompagnement.ftEspaceCandidat && user.accompagnement != Accompagnement.avenirPro;
}

/// Le bloc, avant le plan de l'accueil : 4 lignes quand le conseiller est prévenu des coches, 3 sinon.
class PocCommentCaMarcheAccueil extends StatefulWidget {
  const PocCommentCaMarcheAccueil({super.key, required this.plan});

  final ActionPlan? plan;

  @override
  State<PocCommentCaMarcheAccueil> createState() => _PocCommentCaMarcheAccueilState();
}

class _PocCommentCaMarcheAccueilState extends State<PocCommentCaMarcheAccueil> {
  final _commentCaMarche = PocCommentCaMarche.instance;

  @override
  void initState() {
    super.initState();
    final state = StoreProvider.of<AppState>(context, listen: false).state;
    unawaited(_commentCaMarche.ouvrirSession(jeune: state.userId(), demo: state.demoState));
    _commentCaMarche.addListener(_changement);
  }

  @override
  void dispose() {
    _commentCaMarche.removeListener(_changement);
    super.dispose();
  }

  void _changement() {
    if (mounted) setState(() {});
  }

  // En démo, les tâches déjà faites du plan de la démo ne comptent pas : seule une coche du jeune le cache.
  bool _aDejaCoche(bool demo) {
    if (demo) return ModeDemoPlanAction.instance.aCocheUneTache;
    return widget.plan?.objectives.any((objectif) => objectif.actions.any((action) => action.done)) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    if (!_commentCaMarche.visible) return const SizedBox.shrink();
    final state = StoreProvider.of<AppState>(context, listen: false).state;
    if (_aDejaCoche(state.demoState)) {
      // Après la construction : le masquer redessine l'accueil.
      WidgetsBinding.instance.addPostFrameCallback((_) => _commentCaMarche.masquer());
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: Margins.spacing_base),
      child: PocCommentCaMarcheBloc(
        lignes: pocCocherPrevientLeConseiller(state)
            ? PocOnboardingTextes.commentCaMarcheAvecConseiller
            : PocOnboardingTextes.commentCaMarcheSansConseiller,
        onFermer: _commentCaMarche.masquer,
      ),
    );
  }
}

/// Encart de la maquette : fond info 950, barre bleu France de 4 px à gauche, titre en bleu France, une ligne par
/// emoji, croix de fermeture en haut à droite.
class PocCommentCaMarcheBloc extends StatelessWidget {
  const PocCommentCaMarcheBloc({super.key, required this.lignes, required this.onFermer});

  final List<(String, String)> lignes;
  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) {
    final texte = DsfrTextStyle.bodySm(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 20 / 14);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DsfrColorDecisions.backgroundContrastInfo(context),
          border: Border(left: BorderSide(color: DsfrColorDecisions.borderPlainBlueFrance(context), width: 4)),
        ),
        // La barre de 4 px se dessine à gauche du contenu, pas dessus.
        child: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        headingLevel: 3,
                        child: Text(
                          PocOnboardingTextes.commentCaMarcheTitre,
                          style: DsfrTextStyle.bodyMdBold(
                            color: DsfrColorDecisions.textTitleBlueFrance(context),
                          ).copyWith(height: 24 / 16),
                        ),
                      ),
                      for (final (emoji, ligne) in lignes) ...[
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // A11y 1.1 : l'emoji est décoratif.
                            ExcludeSemantics(child: Text(emoji, style: texte)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(ligne, style: texte)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // La croix de la maquette (24 px, à 16 px du haut et 12 px du bord) dans une zone de 44 px à toucher.
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
                child: IconButton(
                  onPressed: onFermer,
                  tooltip: PocOnboardingTextes.commentCaMarcheFermerA11y,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                  iconSize: 20,
                  icon: Icon(DsfrIcons.systemCloseLine, color: DsfrColorDecisions.textActionHighBlueFrance(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
