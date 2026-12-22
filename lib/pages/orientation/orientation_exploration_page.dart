import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_actions.dart';
import 'package:pass_emploi_app/features/orientation/exploration/orientation_exploration_state.dart';
import 'package:pass_emploi_app/models/orientation/exploration_orientation.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_card_stack.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_widgets.dart';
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
  static const _hauteurMinimaleDeLaPile = 360.0;

  final _stackKey = GlobalKey<OrientationCardStackState>();
  int? _carteSuivie;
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
    if (viewModel.isTerminee) {
      _finish();
      return;
    }
    final courant = viewModel.courant;
    if (courant == null || courant.numero == _carteSuivie) return;
    _carteSuivie = courant.numero;
    OrientationTrackingEvent.carteAffichee(courant.codeRome, courant.numero).send();
  }

  void _onDispose(Store<AppState> store) {
    final state = store.state.orientationExplorationState;
    final courante = state is OrientationExplorationSuccessState ? state.propositionCourante : null;
    if (state is OrientationExplorationSuccessState && courante != null) {
      OrientationTrackingEvent.abandon(courante.codeRome, state.indexCourant + 1).send();
    }
    store.dispatch(OrientationExplorationExitAction());
  }

  // Temporaire, en attendant les écrans de fin de parcours : retour à l'accueil avec un message.
  void _finish() {
    if (_isFinished) return;
    _isFinished = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      navigator.popUntil((route) => route.isFirst);
      showSnackBarWithInformation(navigator.context, Strings.orientationExplorationTerminee);
    });
  }

  Widget _scaffold(BuildContext context, OrientationExplorationViewModel viewModel) {
    final courant = viewModel.courant;
    final isContent = viewModel.displayState == DisplayState.CONTENT && courant != null;
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundAltGrey(context),
      appBar: const BackAppBar(),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isOrientationLargeText(context)) ...[_title(context), const SizedBox(height: Margins.spacing_s)],
            Expanded(child: _body(context, viewModel)),
          ],
        ),
      ),
      bottomNavigationBar: isContent
          ? OrientationBottomBar(
              child: OrientationDecisionBar(onDecision: (decision) => _onButton(viewModel, courant, decision)),
            )
          : null,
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

  Widget _body(BuildContext context, OrientationExplorationViewModel viewModel) {
    final largeText = isOrientationLargeText(context);
    final content = switch (viewModel.displayState) {
      DisplayState.FAILURE => Retry(Strings.miscellaneousErrorRetry, viewModel.retry),
      DisplayState.CONTENT when viewModel.courant != null => _pile(context, viewModel, viewModel.courant!),
      DisplayState.CONTENT => const SizedBox.shrink(),
      _ => const Center(child: CircularProgressIndicator(semanticsLabel: Strings.orientationExplorationLoadingA11y)),
    };
    if (!largeText) return content;
    // Texte agrandi : la page défile, et la pile garde une hauteur fixe pour que la carte reste manipulable.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _title(context),
            const SizedBox(height: Margins.spacing_s),
            SizedBox(height: math.max(constraints.maxHeight, _hauteurMinimaleDeLaPile), child: content),
          ],
        ),
      ),
    );
  }

  Widget _pile(BuildContext context, OrientationExplorationViewModel viewModel, OrientationMetierViewModel courant) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          viewModel.compteur,
          textAlign: TextAlign.end,
          style: DsfrTextStyle.bodySmBold(color: DsfrColorDecisions.textMentionGrey(context)),
        ),
        const SizedBox(height: Margins.spacing_s),
        Expanded(
          child: OrientationCardStack(
            key: _stackKey,
            current: OrientationMetierCard(
              key: ValueKey(courant.idProposition),
              metier: courant,
              // À l'ouverture, le focus va au titre de la page ; ensuite, au titre de chaque nouvelle carte.
              autoFocus: viewModel.indexCourant > 0,
              onDetail: () => _openDetail(viewModel, courant),
            ),
            next: switch (viewModel.suivant) {
              final suivant? => OrientationMetierCard(
                key: ValueKey(suivant.idProposition),
                metier: suivant,
                autoFocus: false,
                onDetail: () {},
              ),
              null => null,
            },
            onSwiped: (decision, {required byGesture}) => _decide(
              viewModel,
              courant,
              decision,
              byGesture ? OrientationDecisionSource.geste : OrientationDecisionSource.bouton,
            ),
          ),
        ),
        const SizedBox(height: Margins.spacing_s),
        Text(
          Strings.orientationSwipeHint,
          textAlign: TextAlign.center,
          style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textMentionGrey(context)),
        ),
        const SizedBox(height: Margins.spacing_s),
      ],
    );
  }

  void _onButton(OrientationExplorationViewModel viewModel, OrientationMetierViewModel metier, DecisionProposition d) {
    final stack = _stackKey.currentState;
    if (stack != null) {
      stack.swipe(d);
    } else {
      _decide(viewModel, metier, d, OrientationDecisionSource.bouton);
    }
  }

  Future<void> _openDetail(OrientationExplorationViewModel viewModel, OrientationMetierViewModel metier) async {
    OrientationTrackingEvent.detail(metier.codeRome, metier.numero).send();
    final decision = await Navigator.of(context).push(OrientationMetierDetailPage.route(metier));
    if (decision == null || !mounted) return;
    _decide(viewModel, metier, decision, OrientationDecisionSource.detail);
  }

  void _decide(
    OrientationExplorationViewModel viewModel,
    OrientationMetierViewModel metier,
    DecisionProposition decision,
    OrientationDecisionSource source,
  ) {
    OrientationTrackingEvent.decision(decision, source, metier.codeRome, metier.numero).send();
    A11yUtils.announce(
      decision == DecisionProposition.aime
          ? Strings.orientationJaimeA11y(metier.libelle)
          : Strings.orientationJePasseA11y(metier.libelle),
    );
    viewModel.decide(metier.idProposition, decision);
  }
}
