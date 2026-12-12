import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/poc_assistant/lumo_demarrage.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_fenetres.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_marque.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_modele.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/group_label_semantics.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_accessible_toggle_switch.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_profil_tile.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';

// POC « assistant IA » : les réglages de Lumo. Le jeune choisit ses rappels et leur fréquence, relit ce que fait Lumo
// et peut effacer sa conversation. La partie « Démonstration » sert à montrer les rappels sans attendre le lendemain.

/// Le bouton de l'en-tête de l'onglet « Lumo » : la roue des réglages (maquettes du 11/12/2026).
IconButton pocAssistantBoutonReglages(BuildContext context) {
  return IconButton(
    onPressed: () => Navigator.of(context).push(PocAssistantReglagesPage.route()),
    tooltip: PocAssistantTextes.reglagesA11y,
    focusColor: DsfrColorDecisions.backgroundTransparent(context),
    // A11y 2.3 : contour de focus DSFR (le focus est celui du bouton, lu juste au-dessus).
    icon: Builder(
      builder: (context) => DsfrFocusWidget(
        isFocused: Focus.maybeOf(context)?.hasPrimaryFocus ?? false,
        child: Padding(
          padding: const EdgeInsets.all(DsfrSpacings.s1w),
          child: Icon(
            DsfrIcons.systemSettings5Line,
            color: DsfrColorDecisions.textActionHighBlueFrance(context),
            size: DsfrSpacings.s3w,
          ),
        ),
      ),
    ),
  );
}

class PocAssistantReglagesPage extends StatefulWidget {
  const PocAssistantReglagesPage({super.key});

  static MaterialPageRoute<void> route() {
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'assistant-ia/reglages'),
      builder: (context) => const PocAssistantReglagesPage(),
    );
  }

  @override
  State<PocAssistantReglagesPage> createState() => _PocAssistantReglagesPageState();
}

class _PocAssistantReglagesPageState extends State<PocAssistantReglagesPage> {
  final PocAssistant _assistant = PocAssistant.instance;

  // Démo : pourquoi le dernier « Passer au lendemain » n'a amené aucun rappel.
  String? _sansRappel;

  Future<void> _effacer() async {
    final confirme = await PocAssistantFenetreEffacer.show(context);
    if (!confirme || !mounted) return;
    _assistant.effacer();
    showSnackBarWithInformation(context, PocAssistantTextes.effacerFait);
  }

  // Le rappel se découvre comme un vrai lendemain : sur l'accueil, avec la notification.
  void _passerAuLendemain() {
    final store = StoreProvider.of<AppState>(context, listen: false);
    final rappel = _assistant.passerAuLendemain(PocAssistantContexte.depuis(store.state));
    if (!rappel) {
      final raison = switch (_assistant.dernierLendemain) {
        PocAssistantLendemain.rappelsCoupes => PocAssistantTextes.demoLendemainRappelsCoupes,
        PocAssistantLendemain.limiteAtteinte => PocAssistantTextes.demoLendemainLimite(_assistant.rappelsParSemaine),
        _ => PocAssistantTextes.demoLendemainSansRappel,
      };
      setState(() => _sansRappel = raison);
      A11yUtils.announce(raison);
      return;
    }
    store.dispatch(HandleDeepLinkAction(PocAccueilDeepLink(), DeepLinkOrigin.inAppNavigation));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      appBar: const BackAppBar(),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _assistant,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(DsfrSpacings.s2w, DsfrSpacings.s1w, DsfrSpacings.s2w, DsfrSpacings.s4w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A11y 7.1 / 10.2 : titre de la page, lu en premier.
                AutoFocusA11y(
                  child: Semantics(
                    headingLevel: 1,
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: DsfrSpacings.s1w,
                      children: [
                        Text(
                          PocAssistantTextes.reglagesTitre,
                          style: DsfrTextStyle.headline2(color: DsfrColorDecisions.textTitleGrey(context)),
                        ),
                        const PocAssistantBadgeIa(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: DsfrSpacings.s1w),
                Text(
                  PocAssistantTextes.reglagesChapo,
                  style: DsfrTextStyle.bodyLg(color: DsfrColorDecisions.textDefaultGrey(context)),
                ),
                const SizedBox(height: DsfrSpacings.s4w),
                const _TitreDeSection(PocAssistantTextes.reglagesRappels),
                const SizedBox(height: DsfrSpacings.s2w),
                _interrupteur(
                  libelle: PocAssistantTextes.reglagesAccueil,
                  aide: PocAssistantTextes.reglagesAccueilAide,
                  valeur: _assistant.rappelsAccueil,
                  onChanged: _assistant.reglerRappelsAccueil,
                ),
                const SizedBox(height: DsfrSpacings.s2w),
                const DsfrDivider(),
                const SizedBox(height: DsfrSpacings.s2w),
                _interrupteur(
                  libelle: PocAssistantTextes.reglagesNotification,
                  aide: PocAssistantTextes.reglagesNotificationAide,
                  valeur: _assistant.rappelsNotification,
                  onChanged: _assistant.reglerRappelsNotification,
                ),
                const SizedBox(height: DsfrSpacings.s2w),
                const DsfrDivider(),
                const SizedBox(height: DsfrSpacings.s2w),
                _Frequence(parSemaine: _assistant.rappelsParSemaine, onChanged: _assistant.reglerRappelsParSemaine),
                const SizedBox(height: DsfrSpacings.s4w),
                const _TitreDeSection(PocAssistantTextes.reglagesConversation),
                const SizedBox(height: DsfrSpacings.s2w),
                DsfrProfilTile(
                  icon: DsfrIcons.systemInformationLine,
                  iconBackgroundColor: DsfrColors.blueFrance925,
                  title: PocAssistantTextes.reglagesCeQuIlFait,
                  description: PocAssistantTextes.reglagesCeQuIlFaitAide,
                  onTap: () => PocLumoDemarrage.show(context),
                ),
                const SizedBox(height: DsfrSpacings.s1w),
                DsfrProfilTile(
                  icon: DsfrIcons.systemLockLine,
                  iconBackgroundColor: DsfrColors.blueFrance925,
                  title: PocAssistantTextes.donneesTitre,
                  onTap: () => PocAssistantFenetreDonnees.show(context),
                ),
                const SizedBox(height: DsfrSpacings.s1w),
                DsfrProfilTile(
                  icon: DsfrIcons.systemDeleteBinLine,
                  iconBackgroundColor: DsfrColors.blueFrance925,
                  title: PocAssistantTextes.reglagesEffacer,
                  description: PocAssistantTextes.reglagesEffacerAide,
                  showChevron: false,
                  onTap: _effacer,
                ),
                const SizedBox(height: DsfrSpacings.s4w),
                _Demonstration(
                  panneSimulee: _assistant.panneSimulee,
                  sansRappel: _sansRappel,
                  onLendemain: _passerAuLendemain,
                  onPanne: _assistant.simulerPanne,
                  albertDisponible: _assistant.albertDisponible,
                  albertActif: _assistant.albertActif,
                  onAlbert: _assistant.reglerAlbert,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _interrupteur({
    required String libelle,
    required String aide,
    required bool valeur,
    required ValueChanged<bool> onChanged,
  }) {
    return DsfrAccessibleToggleSwitch(
      label: libelle,
      description: aide,
      labelLocation: DsfrToggleSwitchLabelLocation.right,
      value: valeur,
      status: valeur ? Strings.notificationsToggleEnabled : Strings.notificationsToggleDisabled,
      onChanged: onChanged,
    );
  }
}

class _TitreDeSection extends StatelessWidget {
  const _TitreDeSection(this.titre);

  final String titre;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      headingLevel: 2,
      child: Text(titre, style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context))),
    );
  }
}

/// « Changer la fréquence » (maquette O4) : Lumo écrit au plus un jour ou deux par semaine, au choix du jeune.
class _Frequence extends StatelessWidget {
  const _Frequence({required this.parSemaine, required this.onChanged});

  final int parSemaine;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          PocAssistantTextes.reglagesFrequence,
          style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textLabelGrey(context)),
        ),
        const SizedBox(height: DsfrSpacings.s0v5),
        Text(
          PocAssistantTextes.reglagesFrequenceAide,
          style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
        ),
        for (var choix = 1; choix <= pocAssistantRappelsParSemaineAuPlus; choix++)
          Padding(
            padding: const EdgeInsets.only(top: DsfrSpacings.s1w),
            // A11y 9.6 : chaque choix reprend la question, affichée au-dessus.
            child: GroupLabelSemantics(
              groupLabel: PocAssistantTextes.reglagesFrequence,
              child: DsfrRadioButton<int>(
                label: PocAssistantTextes.reglagesFrequenceChoix(choix),
                value: choix,
                groupValue: parSemaine,
                size: DsfrComponentSize.md,
                onChanged: (valeur) => onChanged(valeur ?? choix),
              ),
            ),
          ),
      ],
    );
  }
}

/// Outils de la démo, séparés des réglages du jeune par un encadré : ils ne feront pas partie de l'app.
class _Demonstration extends StatelessWidget {
  const _Demonstration({
    required this.panneSimulee,
    required this.sansRappel,
    required this.onLendemain,
    required this.onPanne,
    required this.albertDisponible,
    required this.albertActif,
    required this.onAlbert,
  });

  final bool panneSimulee;

  /// null tant que « Passer au lendemain » amène un rappel ; sinon, la raison à afficher.
  final String? sansRappel;
  final VoidCallback onLendemain;
  final ValueChanged<bool> onPanne;

  /// Essai « Albert » : l'interrupteur n'existe que dans une version compilée avec l'adresse du serveur local.
  final bool albertDisponible;
  final bool albertActif;
  final ValueChanged<bool> onAlbert;

  @override
  Widget build(BuildContext context) {
    final aide = DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundAltGrey(context),
        borderRadius: BorderRadius.circular(DsfrSpacings.s1w),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsfrSpacings.s2w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _TitreDeSection(PocAssistantTextes.demoTitre),
            const SizedBox(height: DsfrSpacings.s2w),
            DsfrButton(
              label: PocAssistantTextes.demoLendemain,
              icon: DsfrIcons.businessCalendarLine,
              variant: DsfrButtonVariant.secondary,
              size: DsfrComponentSize.lg,
              onPressed: onLendemain,
            ),
            const SizedBox(height: DsfrSpacings.s1w),
            Text(PocAssistantTextes.demoLendemainAide, style: aide),
            if (sansRappel case final raison?) ...[
              const SizedBox(height: DsfrSpacings.s1w),
              Text(raison, style: DsfrTextStyle.bodySm(color: DsfrColorDecisions.textDefaultGrey(context))),
            ],
            const SizedBox(height: DsfrSpacings.s3w),
            DsfrAccessibleToggleSwitch(
              label: PocAssistantTextes.demoPanne,
              description: PocAssistantTextes.demoPanneAide,
              labelLocation: DsfrToggleSwitchLabelLocation.right,
              value: panneSimulee,
              status: panneSimulee ? Strings.notificationsToggleEnabled : Strings.notificationsToggleDisabled,
              onChanged: onPanne,
            ),
            if (albertDisponible) ...[
              const SizedBox(height: DsfrSpacings.s3w),
              DsfrAccessibleToggleSwitch(
                label: PocAssistantTextes.demoAlbert,
                description: PocAssistantTextes.demoAlbertAide,
                labelLocation: DsfrToggleSwitchLabelLocation.right,
                value: albertActif,
                status: albertActif ? Strings.notificationsToggleEnabled : Strings.notificationsToggleDisabled,
                onChanged: onAlbert,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
