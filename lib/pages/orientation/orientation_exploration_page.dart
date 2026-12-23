import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/models/orientation/orientation_exploration.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_card_stack.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_widgets.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_resultat_page.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_tracking.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/retry.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';
import 'package:redux/redux.dart';

class OrientationExplorationPage extends StatefulWidget {
  const OrientationExplorationPage({super.key, required this.codesCentreInteret});

  final List<String> codesCentreInteret;

  static Route<void> route(List<String> codesCentreInteret) {
    return MaterialPageRoute<void>(
      builder: (_) => OrientationExplorationPage(codesCentreInteret: codesCentreInteret),
    );
  }

  @override
  State<OrientationExplorationPage> createState() => _OrientationExplorationPageState();
}

class _OrientationExplorationPageState extends State<OrientationExplorationPage> {
  final _stackKey = GlobalKey<OrientationCardStackState>();
  int? _trackedCardNumber;
  DisplayState? _lastDisplayState;
  FinExploration? _lastFinExploration;
  bool _focusNextCard = false;
  bool _isFinished = false;

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: AnalyticsScreenNames.orientationMetiers,
      child: StoreConnector<AppState, OrientationExplorationViewModel>(
        onInit: (store) => store.dispatch(OrientationExplorationRequestAction(widget.codesCentreInteret)),
        onDispose: _onDispose,
        converter: (store) => OrientationExplorationViewModel.create(store, widget.codesCentreInteret),
        onInitialBuild: _onViewModel,
        onDidChange: (_, viewModel) => _onViewModel(viewModel),
        distinct: true,
        builder: (context, viewModel) => _scaffold(context, viewModel),
      ),
    );
  }

  void _onViewModel(OrientationExplorationViewModel viewModel) {
    _announceDisplayState(viewModel.displayState);
    _announceFinExploration(viewModel.finExploration);
    if (viewModel.isTerminee) {
      if (viewModel.finExploration case FinExplorationRetenus(:final metiers)) _finish(metiers);
      return;
    }
    final courant = viewModel.courant;
    if (courant == null || courant.numero == _trackedCardNumber) return;
    _trackedCardNumber = courant.numero;
    OrientationTrackingEvent.carteAffichee(courant.codeRome, courant.numero).send();
  }

  void _announceDisplayState(DisplayState displayState) {
    final previous = _lastDisplayState;
    _lastDisplayState = displayState;
    if (previous == null || previous == displayState) return;
    final message = switch (displayState) {
      DisplayState.FAILURE => Strings.miscellaneousErrorRetry,
      DisplayState.EMPTY => Strings.orientationExplorationVide,
      DisplayState.CONTENT => Strings.orientationExplorationLoadedA11y,
      DisplayState.LOADING => null,
    };
    if (message != null) A11yUtils.announce(message);
  }

  void _announceFinExploration(FinExploration? finExploration) {
    final previous = _lastFinExploration;
    _lastFinExploration = finExploration;
    if (previous.runtimeType == finExploration.runtimeType) return;
    final message = switch (finExploration) {
      FinExplorationEnAttente() => Strings.orientationResultatLoadingA11y,
      FinExplorationEnEchec() => Strings.miscellaneousErrorRetry,
      FinExplorationRetenus() || null => null,
    };
    if (message != null) A11yUtils.announce(message);
  }

  void _onDispose(Store<AppState> store) {
    final state = store.state.orientationExplorationState;
    final courante = state is OrientationExplorationSuccessState ? state.propositionCourante : null;
    if (state is OrientationExplorationSuccessState && courante != null) {
      OrientationTrackingEvent.abandon(courante.codeRome, state.indexCourant + 1).send();
    }
    store.dispatch(OrientationExplorationExitAction());
  }

  void _finish(List<OrientationMetierViewModel> metiers) {
    if (_isFinished) return;
    _isFinished = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (metiers.isEmpty) {
        _showAucunMetier();
      } else {
        Navigator.of(context).pushReplacement(OrientationResultatPage.route(metiers));
      }
    });
  }

  void _showAucunMetier() {
    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    showSnackBarWithInformation(navigator.context, Strings.orientationExplorationTerminee);
  }

  Widget _scaffold(BuildContext context, OrientationExplorationViewModel viewModel) {
    final courant = viewModel.courant;
    final isContent = viewModel.displayState == DisplayState.CONTENT && courant != null;
    final isCompact = isOrientationCompactLayout(context);
    final decisionBar = isContent
        ? OrientationDecisionBar(onDecision: (decision) => _onButton(viewModel, courant, decision))
        : null;
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundAltGrey(context),
      appBar: const BackAppBar(),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_base),
        child: isCompact
            ? _scrollable(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _title(context),
                    const SizedBox(height: Margins.spacing_s),
                    _content(context, viewModel, isCompact: true),
                    if (decisionBar != null) ...[
                      const SizedBox(height: Margins.spacing_base),
                      decisionBar,
                      const SizedBox(height: Margins.spacing_base),
                    ],
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _title(context),
                  const SizedBox(height: Margins.spacing_s),
                  Expanded(child: _content(context, viewModel, isCompact: false)),
                ],
              ),
      ),
      bottomNavigationBar: decisionBar != null && !isCompact ? OrientationBottomBar(child: decisionBar) : null,
    );
  }

  Widget _scrollable(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }

  Widget _title(BuildContext context) {
    return AutoFocusA11y(
      child: Semantics(
        headingLevel: 1,
        child: Text(
          Strings.orientationExplorationTitle,
          style: DsfrTextStyle.headline3(color: DsfrColorDecisions.textTitleGrey(context)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, OrientationExplorationViewModel viewModel, {required bool isCompact}) {
    final courant = viewModel.courant;
    return switch (viewModel.displayState) {
      DisplayState.FAILURE => _failure(viewModel.retry, isCompact: isCompact),
      DisplayState.EMPTY => _empty(context),
      DisplayState.CONTENT when courant != null =>
        isCompact ? _singleCard(context, viewModel, courant) : _stack(context, viewModel, courant),
      DisplayState.CONTENT => _finExploration(viewModel, isCompact: isCompact),
      _ => const Center(child: CircularProgressIndicator(semanticsLabel: Strings.orientationExplorationLoadingA11y)),
    };
  }

  Widget _finExploration(OrientationExplorationViewModel viewModel, {required bool isCompact}) {
    return switch (viewModel.finExploration) {
      FinExplorationEnEchec() => _failure(viewModel.resend, isCompact: isCompact),
      _ => const Center(child: CircularProgressIndicator(semanticsLabel: Strings.orientationResultatLoadingA11y)),
    };
  }

  Widget _failure(VoidCallback onRetry, {required bool isCompact}) {
    final retry = AutoFocusA11y(child: Retry(Strings.miscellaneousErrorRetry, onRetry));
    return isCompact ? retry : _scrollable(retry);
  }

  Widget _empty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Strings.orientationExplorationVide,
            textAlign: TextAlign.center,
            style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
          ),
          const SizedBox(height: Margins.spacing_base),
          DsfrButton(
            label: Strings.back,
            variant: DsfrButtonVariant.secondary,
            size: DsfrComponentSize.lg,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _counter(BuildContext context, OrientationExplorationViewModel viewModel) {
    return Text(
      viewModel.compteur,
      textAlign: TextAlign.end,
      style: DsfrTextStyle.bodySmBold(color: DsfrColorDecisions.textMentionGrey(context)),
    );
  }

  Widget _card(OrientationMetierViewModel metier, {required bool autoFocus, VoidCallback? onDetail}) {
    return OrientationMetierCard(
      key: ValueKey(metier.idProposition),
      metier: metier,
      autoFocus: autoFocus,
      onDetail: onDetail ?? () {},
    );
  }

  Widget _singleCard(
    BuildContext context,
    OrientationExplorationViewModel viewModel,
    OrientationMetierViewModel courant,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _counter(context, viewModel),
        const SizedBox(height: Margins.spacing_s),
        _card(courant, autoFocus: _focusNextCard, onDetail: () => _openDetail(viewModel, courant)),
      ],
    );
  }

  Widget _stack(BuildContext context, OrientationExplorationViewModel viewModel, OrientationMetierViewModel courant) {
    final suivant = viewModel.suivant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _counter(context, viewModel),
        const SizedBox(height: Margins.spacing_s),
        Expanded(
          child: OrientationCardStack(
            key: _stackKey,
            current: _card(courant, autoFocus: _focusNextCard, onDetail: () => _openDetail(viewModel, courant)),
            next: suivant == null ? null : _card(suivant, autoFocus: false),
            onSwiped: (decision, {required byGesture}) => _decide(
              viewModel,
              courant,
              decision,
              byGesture ? OrientationDecisionSource.geste : OrientationDecisionSource.bouton,
            ),
          ),
        ),
        const SizedBox(height: Margins.spacing_s),
        ExcludeSemantics(
          child: Text(
            Strings.orientationSwipeHint,
            textAlign: TextAlign.center,
            style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
          ),
        ),
        const SizedBox(height: Margins.spacing_s),
      ],
    );
  }

  void _onButton(
    OrientationExplorationViewModel viewModel,
    OrientationMetierViewModel metier,
    DecisionProposition decision,
  ) {
    final stack = _stackKey.currentState;
    if (stack != null) {
      stack.swipe(decision);
    } else {
      _decide(viewModel, metier, decision, OrientationDecisionSource.bouton);
    }
  }

  Future<void> _openDetail(OrientationExplorationViewModel viewModel, OrientationMetierViewModel metier) async {
    OrientationTrackingEvent.detail(metier.codeRome, metier.numero).send();
    final route = OrientationMetierDetailPage.route(metier);
    final decision = await Navigator.of(context).push(route);
    if (decision == null) return;
    await route.completed;
    if (!mounted) return;
    _decide(viewModel, metier, decision, OrientationDecisionSource.detail);
  }

  void _decide(
    OrientationExplorationViewModel viewModel,
    OrientationMetierViewModel metier,
    DecisionProposition decision,
    OrientationDecisionSource source,
  ) {
    _focusNextCard = source == OrientationDecisionSource.detail;
    if (!viewModel.decide(metier.idProposition, decision)) return;
    OrientationTrackingEvent.decision(decision, source, metier.codeRome, metier.numero).send();
    if (!_focusNextCard) A11yUtils.announce(viewModel.announceDecision(metier, decision));
  }
}
