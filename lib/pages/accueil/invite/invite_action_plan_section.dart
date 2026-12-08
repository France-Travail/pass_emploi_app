import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_tracking.dart';
import 'package:pass_emploi_app/features/deep_link/deep_link_actions.dart';
import 'package:pass_emploi_app/features/mode_demo/mode_demo_offline.dart';
import 'package:pass_emploi_app/models/action_plan/action_plan.dart';
import 'package:pass_emploi_app/models/deep_link.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_emploi_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_immersion_page.dart';
import 'package:pass_emploi_app/pages/recherche/recherche_offre_service_civique_page.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_fenetre_retour.dart';
import 'package:pass_emploi_app/poc_aides/poc_aides_jeunes.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant.dart';
import 'package:pass_emploi_app/poc_assistant/poc_assistant_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/objectif_choisi.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers.dart';
import 'package:pass_emploi_app/poc_orientation/widgets/entree_parcours_metiers.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/external_links.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/expandable_header_semantics.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';
import 'package:pass_emploi_app/widgets/onboarding/onboarding_showcase.dart';

class InviteActionPlanSection extends StatelessWidget {
  const InviteActionPlanSection({
    super.key,
    required this.plan,
    required this.onToggleDone,
    required this.onDelete,
    required this.onFeedback,
    this.onObjectiveExpanded,
  });

  final ActionPlan? plan;
  final void Function(String actionId) onToggleDone;
  final void Function(String actionId) onDelete;
  final void Function(String objectiveId) onFeedback;
  final VoidCallback? onObjectiveExpanded;

  @override
  Widget build(BuildContext context) {
    final objectives = (plan?.objectives ?? const <ActionPlanObjective>[])
        .where((objective) => objective.actions.isNotEmpty)
        .toList();
    if (objectives.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < objectives.length; i++) ...[
          if (i > 0) const DsfrDivider(),
          _ObjectiveAccordion(
            objective: objectives[i],
            onToggleDone: onToggleDone,
            onDelete: onDelete,
            onFeedback: () => onFeedback(objectives[i].id),
            onExpanded: onObjectiveExpanded,
            withShowcase: i == 0,
          ),
        ],
        const DsfrDivider(),
      ],
    );
  }
}

class _ObjectiveAccordion extends StatefulWidget {
  const _ObjectiveAccordion({
    required this.objective,
    required this.onToggleDone,
    required this.onDelete,
    required this.onFeedback,
    this.onExpanded,
    this.withShowcase = false,
  });

  final ActionPlanObjective objective;
  final void Function(String actionId) onToggleDone;
  final void Function(String actionId) onDelete;
  final VoidCallback onFeedback;
  final VoidCallback? onExpanded;
  final bool withShowcase;

  @override
  State<_ObjectiveAccordion> createState() => _ObjectiveAccordionState();
}

class _ObjectiveAccordionState extends State<_ObjectiveAccordion> with MaterialStateMixin<_ObjectiveAccordion> {
  bool _expanded = false;
  bool _showAll = false;
  final GlobalKey _firstRevealedActionKey = GlobalKey();
  static const _initialVisible = 5;
  static const _animationCurve = Curves.ease;

  // POC : l'objectif choisi sur « C'est prêt » (« Commencer par cet objectif ») s'ouvre à sa place en arrivant du
  // questionnaire ; l'écran défile jusqu'à lui et le lecteur d'écran se place sur son en-tête.
  final GlobalKey _enTeteKey = GlobalKey();

  // POC parcours métiers : l'objectif « Découvrir des métiers » commence par la tuile du test (ou « Mes métiers »).
  static const _themeDecouvrirMetiers = 'DECOUVRIR_METIERS';

  @override
  void initState() {
    super.initState();
    tacheAjouteeAuPlan.addListener(_tacheAjouteeChangee);
    if (_contientLaTacheAjoutee(widget.objective.actions)) _expanded = true;
    if (PocObjectifChoisi.instance.ouvrirALArrivee(widget.objective.id)) {
      _expanded = true;
      // Une fois l'accueil affiché : l'écran défile jusqu'à l'objectif, puis le lecteur d'écran s'y place.
      Future<void>.delayed(AnimationDurations.slow, _montrerLObjectifChoisi);
    }
  }

  // L'écran défile juste assez pour montrer l'en-tête de l'objectif et le début de ses suggestions, en gardant le plus
  // possible du haut de l'accueil (« Comment ça marche ? ») ; l'en-tête ne remonte pas sous la barre du haut.
  void _montrerLObjectifChoisi() {
    final enTeteContext = _enTeteKey.currentContext;
    if (!mounted || enTeteContext == null || !enTeteContext.mounted) return;
    final enTete = enTeteContext.findRenderObject();
    final objectif = context.findRenderObject();
    final defilement = Scrollable.maybeOf(enTeteContext)?.position;
    final viewport = enTete == null ? null : RenderAbstractViewport.maybeOf(enTete);
    if (enTete != null && objectif is RenderBox && defilement != null && viewport != null) {
      final ecran = defilement.viewportDimension;
      final hautDeLEnTete = viewport.getOffsetToReveal(enTete, 0).offset - defilement.pixels;
      final aMontrer = objectif.size.height < ecran * 0.6 ? objectif.size.height : ecran * 0.6;
      final depassement = hautDeLEnTete + aMontrer - ecran;
      final plafond = hautDeLEnTete - ecran * 0.2;
      final deplacement = depassement < plafond ? depassement : plafond;
      if (deplacement > 0) {
        final cible = defilement.pixels + deplacement;
        unawaited(
          defilement.animateTo(
            cible > defilement.maxScrollExtent ? defilement.maxScrollExtent : cible,
            duration: AnimationDurations.slow,
            curve: Curves.easeInOut,
          ),
        );
      }
    }
    _enTeteKey.requestFocusDelayed(duration: AnimationDurations.slow);
  }

  @override
  void didUpdateWidget(covariant _ObjectiveAccordion oldWidget) {
    super.didUpdateWidget(oldWidget);
    // La suggestion ajoutée depuis la fiche d'un métier arrive avec le plan rechargé : l'objectif s'ouvre dessus.
    if (_contientLaTacheAjoutee(widget.objective.actions) && !_contientLaTacheAjoutee(oldWidget.objective.actions)) {
      _expanded = true;
    }
  }

  @override
  void dispose() {
    tacheAjouteeAuPlan.removeListener(_tacheAjouteeChangee);
    super.dispose();
  }

  bool _contientLaTacheAjoutee(List<ActionPlanAction> actions) {
    final id = tacheAjouteeAuPlan.value;
    return id != null && actions.any((action) => action.id == id && !action.done);
  }

  void _tacheAjouteeChangee() {
    if (!mounted) return;
    setState(() {
      if (_contientLaTacheAjoutee(widget.objective.actions)) _expanded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final objective = widget.objective;
    final visibleActions = _showAll ? objective.actions : objective.actions.take(_initialVisible).toList();
    final hasMore = objective.actions.length > _initialVisible;

    void toggle() {
      final willExpand = !_expanded;
      setState(() => _expanded = willExpand);
      if (willExpand) widget.onExpanded?.call();
      ActionPlanTrackingEvent(
        willExpand
            ? AnalyticsEventNames.actionPlanObjectiveExpandedAction
            : AnalyticsEventNames.actionPlanObjectiveCollapsedAction,
        name: objective.theme,
        value: willExpand ? objective.totalCount : null,
      ).send();
    }

    // POC assistant IA : un objectif ajouté « en parlant » à l'assistant porte le badge « Nouveau ».
    final nouveau = PocAssistant.instance.estNouveau(objective.id);
    final title = Text(
      objective.title,
      style: DsfrTextStyle.bodyMdMedium(
        color: DsfrColorDecisions.textTitleBlueFrance(context),
      ),
    );

    // A11y : un seul nœud bouton, avec la progression explicitée et l'état déplié/replié (A11y 5.5).
    final header = ExpandableHeaderSemantics(
      key: _enTeteKey,
      label: [
        objective.title,
        if (nouveau) PocAssistantTextes.nouveau,
        Strings.inviteAccueilProgressA11y(objective.doneCount, objective.totalCount),
      ].join(', '),
      expanded: _expanded,
      onTap: toggle,
      child: InkWell(
        onTap: toggle,
        // Le fond opaque masque le surlignage d'encre : le contour DSFR rend le focus clavier visible.
        focusColor: DsfrColorDecisions.backgroundTransparent(context),
        onFocusChange: updateMaterialState(WidgetState.focused),
        child: DsfrFocusWidget(
          isFocused: isFocused,
          child: AnimatedContainer(
            duration: AnimationDurations.medium,
            curve: _animationCurve,
            color: _expanded
                ? DsfrColorDecisions.backgroundActionLowBlueFrance(context)
                : DsfrColorDecisions.backgroundDefaultGrey(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Margins.spacing_base,
                vertical: Margins.spacing_s,
              ),
              child: Row(
                children: [
                  _EmojiAvatar(
                    emoji: actionPlanEmojiForTheme(objective.theme),
                    color: actionPlanColorForTheme(objective.theme),
                  ),
                  const SizedBox(width: Margins.spacing_base),
                  Expanded(
                    child: nouveau
                        ? Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: DsfrSpacings.s1w,
                            runSpacing: DsfrSpacings.s1v,
                            children: [
                              title,
                              const DsfrBadge(
                                label: PocAssistantTextes.nouveau,
                                type: DsfrBadgeType.success,
                                size: DsfrComponentSize.sm,
                              ),
                            ],
                          )
                        : title,
                  ),
                  DsfrBadge(
                    label: Strings.inviteAccueilProgressBadge(
                      objective.doneCount,
                      objective.totalCount,
                    ),
                    type: objective.isComplete ? DsfrBadgeType.success : DsfrBadgeType.news,
                    size: DsfrComponentSize.sm,
                    withIcon: true,
                  ),
                  const SizedBox(width: Margins.spacing_base),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: AnimationDurations.medium,
                    curve: _animationCurve,
                    child: Icon(
                      DsfrIcons.systemArrowDownSLine,
                      color: DsfrColorDecisions.textActionHighBlueFrance(
                        context,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.withShowcase
            ? OnboardingShowcase(
                source: ShowcaseSource.planAction,
                bottom: true,
                child: header,
              )
            : header,
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.fromLTRB(
              Margins.spacing_s,
              0,
              Margins.spacing_s,
              Margins.spacing_s,
            ),
            child: AnimatedSize(
              duration: AnimationDurations.medium,
              curve: _animationCurve,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  if (objective.theme == _themeDecouvrirMetiers) ...[
                    const SizedBox(height: Margins.spacing_s),
                    const SizedBox(width: double.infinity, child: EntreeParcoursMetiers()),
                  ],
                  for (var i = 0; i < visibleActions.length; i++) ...[
                    const SizedBox(height: Margins.spacing_s),
                    InviteActionPlanActionTile(
                      focusKey: _showAll && i == _initialVisible ? _firstRevealedActionKey : null,
                      encadree: visibleActions[i].id == tacheAjouteeAuPlan.value,
                      action: visibleActions[i],
                      onToggleDone: () => widget.onToggleDone(visibleActions[i].id),
                      onDelete: () => widget.onDelete(visibleActions[i].id),
                    ),
                  ],
                  if (hasMore && !_showAll) ...[
                    const SizedBox(height: Margins.spacing_s),
                    DsfrButton(
                      label: Strings.inviteAccueilAfficherPlus,
                      variant: DsfrButtonVariant.secondary,
                      size: DsfrComponentSize.lg,
                      onPressed: () {
                        setState(() => _showAll = true);
                        // A11y 10.2 : placer le focus sur la première action nouvellement affichée.
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _firstRevealedActionKey.requestFocusDelayed(),
                        );
                        ActionPlanTrackingEvent(
                          AnalyticsEventNames.actionPlanShowMoreAction,
                          name: objective.theme,
                          value: objective.totalCount - _initialVisible,
                        ).send();
                      },
                    ),
                  ],
                  if (!hasMore || _showAll) ...[
                    const SizedBox(height: Margins.spacing_s),
                    InviteObjectiveFeedback(
                      objective: objective,
                      onFeedback: widget.onFeedback,
                    ),
                  ],
                ],
              ),
            ),
          ),
          crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: AnimationDurations.medium,
          sizeCurve: _animationCurve,
        ),
      ],
    );
  }
}

class InviteActionPlanActionTile extends StatefulWidget {
  const InviteActionPlanActionTile({
    super.key,
    required this.action,
    required this.onToggleDone,
    required this.onDelete,
    this.focusKey,
    this.encadree = false,
  });

  final ActionPlanAction action;
  final VoidCallback onToggleDone;
  final VoidCallback onDelete;
  final GlobalKey? focusKey;

  /// POC parcours métiers : la suggestion que le jeune vient d'ajouter depuis la fiche d'un métier est encadrée en bleu
  /// France (2 px), le temps qu'il la voie (maquette D-Accueil).
  final bool encadree;

  @override
  State<InviteActionPlanActionTile> createState() => _InviteActionPlanActionTileState();
}

class _InviteActionPlanActionTileState extends State<InviteActionPlanActionTile> {
  bool _cardFocused = false;
  bool _deleteFocused = false;

  ActionPlanAction get action => widget.action;

  // A11y 9.11 : la suppression est confirmée dans une fenêtre DSFR, comme la sortie du questionnaire.
  Future<void> _delete() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: DsfrColorDecisions.backgroundTransparent(context),
      barrierColor: DsfrColorDecisions.backgroundOverlayGrey(context),
      barrierLabel: Strings.bottomSheetBarrierLabel,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Theme(
        data: Theme.of(context).brightness == Brightness.dark ? PassEmploiTheme.darkData : PassEmploiTheme.data,
        child: DsfrModal(
          isDismissible: true,
          closeLabel: Strings.close,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // A11y : le titre est un en-tête et reçoit le focus du lecteur d'écran à l'ouverture.
              AutoFocusA11y(
                child: Semantics(
                  headingLevel: 1,
                  child: Text(
                    Strings.inviteAccueilDeleteConfirmTitle,
                    style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context)),
                  ),
                ),
              ),
              const SizedBox(height: DsfrSpacings.s2w),
              Text(
                action.label,
                style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
              ),
              const SizedBox(height: DsfrSpacings.s4w),
              DsfrButton(
                label: Strings.suppressionLabel,
                variant: DsfrButtonVariant.primary,
                size: DsfrComponentSize.lg,
                onPressed: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: DsfrSpacings.s2w),
              DsfrButton(
                label: Strings.cancelLabel,
                variant: DsfrButtonVariant.secondary,
                size: DsfrComponentSize.lg,
                onPressed: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) return;
    widget.onDelete();
    A11yUtils.announce(Strings.inviteAccueilActionDeletedA11y(action.label));
  }

  String? get _hintCase {
    if (!action.done && action.declarationRequise) {
      return Strings.actionPlanDeclarationOuvreFormulaireA11y;
    }
    return _hasLink ? null : action.serviceName;
  }

  bool get _hasScreen => action.screen != null;

  bool get _hasLink => action.kind == ActionPlanActionKind.link && action.url != null && action.url!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    // A11y 2.3 : contour de focus DSFR sur la carte (à lien) et sur la corbeille, à la place du voile gris.
    return DsfrFocusWidget(
      isFocused: _cardFocused,
      borderRadius: BorderRadius.circular(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: action.done
              ? DsfrColorDecisions.artworkDecorativeBlueFrance(context)
              : DsfrColorDecisions.backgroundDefaultGrey(context),
          borderRadius: BorderRadius.circular(8),
          border: widget.encadree && !action.done
              ? Border.all(color: DsfrColorDecisions.borderActionHighBlueFrance(context), width: 2)
              : Border.all(color: DsfrColorDecisions.borderDefaultGrey(context)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _hasLink
                ? _openLink
                : _hasScreen
                ? _openScreen
                : null,
            // A11y : l'action de lien est portée par le nœud « lien » dédié ci-dessous.
            excludeFromSemantics: true,
            borderRadius: BorderRadius.circular(8),
            focusColor: DsfrColorDecisions.backgroundTransparent(context),
            onFocusChange: (focused) => setState(() => _cardFocused = focused),
            child: Padding(
              padding: const EdgeInsets.all(Margins.spacing_base),
              // A11y 10.2 (contre-visite Access42 du 06/11/2026) : ordre de lecture case, lien, corbeille. Sans clé
              // de tri, Flutter ordonne selon la position : quand le libellé tient sur deux lignes, le lien passe sous
              // le haut de la corbeille et TalkBack le lit après elle. Le nœud de la carte limite le tri à ses éléments.
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Builder(
                      builder: (caseContext) => Semantics(
                        key: widget.focusKey,
                        container: true,
                        sortKey: const OrdinalSortKey(1),
                        // Sans `enabled: true` explicite, iOS annonce la case « estompé » (désactivée).
                        enabled: true,
                        checked: action.done,
                        label: action.label,
                        hint: _hintCase,
                        onTap: () {
                          widget.onToggleDone();
                          // A11y 5.5 : sans cet évènement, TalkBack (avant Android 16) n'annonçait pas le nouvel état.
                          A11yUtils.notifyTap(caseContext);
                        },
                        excludeSemantics: true,
                        child: _FocusableCheckbox(
                          done: action.done,
                          onTap: widget.onToggleDone,
                        ),
                      ),
                    ),
                    const SizedBox(width: Margins.spacing_xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // A11y : libellé déjà porté par la case à cocher.
                          ExcludeSemantics(
                            child: Text(
                              action.label,
                              style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textLabelGrey(context)),
                            ),
                          ),
                          if (_hasLink)
                            Semantics(
                              container: true,
                              sortKey: const OrdinalSortKey(2),
                              // A11y 5.1 : rôle lien, y compris sur Android (voir ExternalLinkSemantics).
                              child: ExternalLinkSemantics(
                                label: action.serviceName ?? action.label,
                                url: action.url,
                                onTap: _openLink,
                                child: _serviceName(context),
                              ),
                            )
                          else if (action.serviceName != null)
                            ExcludeSemantics(child: _serviceName(context)),
                          if (_hasScreen)
                            Semantics(
                              container: true,
                              sortKey: const OrdinalSortKey(3),
                              button: true,
                              label: Strings.actionPlanEcranLabel(action.screen!),
                              onTap: _openScreen,
                              excludeSemantics: true,
                              child: _screenLink(context),
                            ),
                        ],
                      ),
                    ),
                    Semantics(
                      container: true,
                      sortKey: const OrdinalSortKey(4),
                      child: DsfrFocusWidget(
                        isFocused: _deleteFocused,
                        child: Focus(
                          canRequestFocus: false,
                          skipTraversal: true,
                          onFocusChange: (focused) => setState(() => _deleteFocused = focused),
                          child: IconButton(
                            onPressed: _delete,
                            tooltip: Strings.inviteAccueilDeleteActionA11y(action.label),
                            focusColor: DsfrColorDecisions.backgroundTransparent(context),
                            icon: Icon(
                              DsfrIcons.systemDeleteBinFill,
                              color: DsfrColorDecisions.textActionHighBlueFrance(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _screenLink(BuildContext context) {
    final color = DsfrColorDecisions.textActionHighBlueFrance(context);
    return Row(
      children: [
        Flexible(
          child: Text(
            Strings.actionPlanEcranLabel(action.screen!),
            style: DsfrTextStyle.bodySm(color: color).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: color,
            ),
          ),
        ),
        const SizedBox(width: Margins.spacing_xs),
        Icon(DsfrIcons.systemArrowRightSLine, size: 16, color: color),
      ],
    );
  }

  Widget _serviceName(BuildContext context) {
    if (action.serviceName == null) return const SizedBox.shrink();
    return Row(
      children: [
        Flexible(
          child: Text(
            action.serviceName!,
            style:
                DsfrTextStyle.bodySm(
                  color: DsfrColorDecisions.textActionHighBlueFrance(
                    context,
                  ),
                ).copyWith(
                  decoration: _hasLink ? TextDecoration.underline : null,
                  decorationColor: _hasLink
                      ? DsfrColorDecisions.textActionHighBlueFrance(
                          context,
                        )
                      : null,
                ),
          ),
        ),
        if (_hasLink) ...[
          const SizedBox(width: Margins.spacing_xs),
          Padding(
            // manually ajusted to match the text
            padding: const EdgeInsets.only(top: 2.0),
            child: Icon(
              // POC Aides Jeunes : le simulateur s'ouvre dans l'app, pas dans le navigateur.
              pocEstLaTacheAidesJeunes(action) ? DsfrIcons.systemArrowRightSLine : DsfrIcons.systemExternalLinkLine,
              size: 12,
              color: DsfrColorDecisions.textActionHighBlueFrance(
                context,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openScreen() async {
    ActionPlanTrackingEvent(
      AnalyticsEventNames.actionPlanActionOpenedAction,
      name: action.label,
    ).send();
    // Navigator et store capturés avant le changement d'onglet, le context n'étant plus garanti ensuite.
    final navigator = Navigator.of(context);
    final store = StoreProvider.of<AppState>(context);
    void goTo(DeepLink deepLink) => store.dispatch(HandleDeepLinkAction(deepLink, DeepLinkOrigin.inAppNavigation));

    // Les pages de recherche s'ouvrent sans lancer de recherche : l'utilisateur renseigne ou ajuste ses critères.
    final route = switch (action.screen!) {
      ActionPlanScreen.evenements => null,
      ActionPlanScreen.offresEmploi => RechercheOffreEmploiPage.materialPageRoute(onlyAlternance: false),
      ActionPlanScreen.offresAlternance => RechercheOffreEmploiPage.materialPageRoute(onlyAlternance: true),
      ActionPlanScreen.offresServiceCivique => RechercheOffreServiceCiviquePage.materialPageRoute(),
      ActionPlanScreen.offresImmersions => RechercheOffreImmersionPage.materialPageRoute(),
    };
    goTo(route == null ? EventListDeepLink() : RechercheDeepLink());
    if (route == null) return;
    // Le changement d'onglet ferme tous les écrans empilés (RouterPage._removeAllScreensAboveRouterPage) :
    // on attend qu'il soit passé avant de pousser la page de recherche.
    await Future<void>.delayed(Duration.zero);
    navigator.push(route);
  }

  void _openLink() {
    ActionPlanTrackingEvent(
      AnalyticsEventNames.actionPlanActionOpenedAction,
      name: [
        action.label,
        if (action.serviceName != null) action.serviceName,
      ].join(' | '),
    ).send();
    unawaited(_ouvrirLeLien(action));
  }

  // POC Aides Jeunes : le simulateur s'ouvre dans l'app (les autres sites, dans le navigateur). Quand le jeune le
  // referme, « Tu as pu faire la simulation ? » ; « Oui, c'est fait » suit la même règle qu'une coche.
  Future<void> _ouvrirLeLien(ActionPlanAction ouverte) async {
    final simulateurReferme = await PocAidesJeunes.ouvrirLienDuPlan(context, ouverte.url!);
    // Le plan a pu être relu pendant la simulation : la question porte sur la même suggestion, si elle reste à faire.
    bool resteAFaire() => widget.action.id == ouverte.id && !widget.action.done;
    if (!simulateurReferme || !mounted || !resteAFaire()) return;
    final reponse = await PocAidesFenetreRetour.show(context, widget.action);
    if (reponse == PocAidesReponseRetour.oui && mounted && resteAFaire()) widget.onToggleDone();
  }
}

/// Case à cocher atteignable et activable au clavier (Tab + Entrée/Espace),
/// avec contour de focus DSFR.
class _FocusableCheckbox extends StatefulWidget {
  const _FocusableCheckbox({required this.done, required this.onTap});

  final bool done;
  final VoidCallback onTap;

  @override
  State<_FocusableCheckbox> createState() => _FocusableCheckboxState();
}

class _FocusableCheckboxState extends State<_FocusableCheckbox> with MaterialStateMixin<_FocusableCheckbox> {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(4),
      focusColor: DsfrColorDecisions.backgroundTransparent(context),
      onFocusChange: updateMaterialState(WidgetState.focused),
      child: DsfrFocusWidget(
        isFocused: isFocused,
        // Zone tactile d'au moins 44 x 44.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: DsfrCheckboxIcon(
              value: widget.done,
              size: DsfrComponentSize.md,
            ),
          ),
        ),
      ),
    );
  }
}

class InviteObjectiveFeedback extends StatelessWidget {
  const InviteObjectiveFeedback({
    super.key,
    required this.objective,
    required this.onFeedback,
  });

  final ActionPlanObjective objective;
  final VoidCallback onFeedback;

  void _answer(BuildContext context, {required bool useful}) {
    ActionPlanTrackingEvent(
      useful
          ? AnalyticsEventNames.actionPlanObjectiveUsefulAction
          : AnalyticsEventNames.actionPlanObjectiveNotUsefulAction,
      name: objective.theme,
    ).send();
    if (!useful) launchExternalUrlUnlessDemo(context, ExternalLinks.actionPlanObjectiveFeedback);
    onFeedback();
    // A11y : les boutons disparaissent au profit du remerciement.
    A11yUtils.announce(Strings.inviteAccueilObjectiveFeedbackThanks);
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = DsfrTextStyle.bodyLgBold(
      color: DsfrColorDecisions.textTitleGrey(context),
    );
    return Container(
      width: double.infinity,
      color: DsfrColorDecisions.artworkDecorativeBlueFrance(context),
      padding: const EdgeInsets.all(DsfrSpacings.s2w),
      child: objective.feedbackGiven
          ? Text(
              Strings.inviteAccueilObjectiveFeedbackThanks,
              style: titleStyle,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A11y 7.1 : titre du bloc de retour sur les actions.
                Semantics(
                  headingLevel: 3,
                  child: Text(
                    Strings.inviteAccueilObjectiveFeedbackTitle,
                    style: titleStyle,
                  ),
                ),
                const SizedBox(height: DsfrSpacings.s3v),
                Wrap(
                  spacing: DsfrSpacings.s3v,
                  runSpacing: DsfrSpacings.s3v,
                  children: [
                    DsfrButton(
                      label: Strings.inviteAccueilObjectiveFeedbackYes,
                      icon: DsfrIcons.systemThumbUpLine,
                      variant: DsfrButtonVariant.tertiary,
                      size: DsfrComponentSize.md,
                      onPressed: () => _answer(context, useful: true),
                    ),
                    // A11y 5.1 : « Pas vraiment » ouvre un formulaire web : c'est un lien, dont l'indication
                    // précise la destination que le libellé ne dit pas.
                    ExternalLinkSemantics(
                      label: Strings.inviteAccueilObjectiveFeedbackNo,
                      hint: Strings.inviteAccueilObjectiveFeedbackNoA11y,
                      url: ExternalLinks.actionPlanObjectiveFeedback,
                      onTap: () => _answer(context, useful: false),
                      child: DsfrButton(
                        label: Strings.inviteAccueilObjectiveFeedbackNo,
                        icon: DsfrIcons.systemThumbDownLine,
                        variant: DsfrButtonVariant.tertiary,
                        size: DsfrComponentSize.md,
                        onPressed: () => _answer(context, useful: false),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _EmojiAvatar extends StatelessWidget {
  const _EmojiAvatar({required this.emoji, required this.color});

  final String emoji;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(15),
      ),
      // A11y : emoji décoratif.
      child: ExcludeSemantics(
        child: Text(
          emoji,
          style: TextStyle(
            fontSize: 24,
            // Force color emoji on iOS for dingbats like ✈️ (U+2708).
            fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? 'Apple Color Emoji' : null,
          ),
        ),
      ),
    );
  }
}

// Emojis/colors mirror QuestionnaireObjectif / QuestionnaireFrein themes
// returned by the plan-action API (GoalDto / ObstacleDto codes).
String actionPlanEmojiForTheme(String theme) => switch (theme) {
  // Goals
  'ORIENTER' => '🧭',
  'DECOUVRIR_METIERS' => '🔎',
  'FORMER' => '📚',
  'STAGE_IMMERSION' => '👀',
  'ALTERNANCE' => '🔧',
  'EMPLOI' => '💼',
  'ENGAGER' => '🤝',
  'MOBILITE_INTERNATIONALE' => '✈️',
  'ACCOMPAGNE' => '🧰',
  'CREER_ACTIVITE' => '🚀',
  'VIE_QUOTIDIENNE' => '🍿',
  // Obstacles
  'PAS_DE_PERMIS' => '🚗',
  'PAS_DE_TRANSPORT' => '🚌',
  'PAS_DE_LOGEMENT' => '🏠',
  'MANQUE_CONFIANCE' => '😟',
  'FIN_DE_MOIS' => '💶',
  'PAS_DE_DIPLOME' => '🎓',
  'PEU_EXPERIENCE' => '💼',
  'HANDICAP' => '♿',
  'SANTE' => '🩺',
  'GARDE_ENFANT' => '👶',
  'NUMERIQUE' => '💻',
  'FRANCAIS' => '🗣️',
  'RIEN_NE_ME_BLOQUE' => '✅',
  _ => '🎯',
};

Color actionPlanColorForTheme(String theme) => switch (theme) {
  // Goals
  'ORIENTER' => DsfrColors.pinkTuile950,
  'DECOUVRIR_METIERS' => DsfrColors.greenTilleulVerveine950,
  'FORMER' => DsfrColors.purpleGlycine950,
  'STAGE_IMMERSION' => DsfrColors.greenArchipel950,
  'ALTERNANCE' => DsfrColors.blueEcume950,
  'EMPLOI' => DsfrColors.greenEmeraude975,
  'ENGAGER' => DsfrColors.yellowTournesol950,
  'MOBILITE_INTERNATIONALE' => DsfrColors.purpleGlycine950,
  'ACCOMPAGNE' => DsfrColors.yellowMoutarde950,
  'CREER_ACTIVITE' => DsfrColors.greenBourgeon975,
  'VIE_QUOTIDIENNE' => DsfrColors.pinkTuile950,
  // Obstacles
  'PAS_DE_PERMIS' => DsfrColors.greenTilleulVerveine950,
  'PAS_DE_TRANSPORT' => DsfrColors.blueFrance950,
  'PAS_DE_LOGEMENT' => DsfrColors.greenEmeraude950,
  'MANQUE_CONFIANCE' => DsfrColors.warning950,
  'FIN_DE_MOIS' => DsfrColors.brownCafeCreme925,
  'PAS_DE_DIPLOME' => DsfrColors.beigeGrisGaletMain702Active,
  'PEU_EXPERIENCE' => DsfrColors.success950,
  'HANDICAP' => DsfrColors.greenMenthe950,
  'SANTE' => DsfrColors.purpleGlycine925,
  'GARDE_ENFANT' => DsfrColors.blueEcume925,
  'NUMERIQUE' => DsfrColors.yellowMoutarde950,
  'FRANCAIS' => DsfrColors.greenEmeraude925,
  'RIEN_NE_ME_BLOQUE' => DsfrColors.purpleGlycine950,
  _ => DsfrColors.blueCumulus950,
};
