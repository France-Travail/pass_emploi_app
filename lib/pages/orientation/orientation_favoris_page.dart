import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_aucun_favori_content.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_detail_page.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_metier_tile.dart';
import 'package:pass_emploi_app/pages/orientation/orientation_questions_page.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_exploration_view_model.dart';
import 'package:pass_emploi_app/presentation/orientation/orientation_favoris_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/buttons/tertiary_icon_button.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/retry.dart';
import 'package:pass_emploi_app/widgets/snack_bar/show_snack_bar.dart';

class OrientationFavorisPage extends StatefulWidget {
  const OrientationFavorisPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const OrientationFavorisPage());
  }

  @override
  State<OrientationFavorisPage> createState() => _OrientationFavorisPageState();
}

class _OrientationFavorisPageState extends State<OrientationFavorisPage> {
  final Map<String, GlobalKey> _tileKeys = {};
  final GlobalKey _titleKey = GlobalKey();
  DisplayState? _lastDisplayState;

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: AnalyticsScreenNames.orientationFavoris,
      child: StoreConnector<AppState, OrientationFavorisViewModel>(
        onInit: (store) => store.dispatch(OrientationFavorisRequestAction()),
        converter: OrientationFavorisViewModel.create,
        onInitialBuild: (viewModel) => _onViewModel(null, viewModel),
        onDidChange: _onViewModel,
        distinct: true,
        builder: (context, viewModel) => _scaffold(context, viewModel),
      ),
    );
  }

  void _onViewModel(OrientationFavorisViewModel? previous, OrientationFavorisViewModel viewModel) {
    _announceDisplayState(viewModel.displayState);
    if (previous == null) return;
    _onRetrait(previous, viewModel);
    _onRetraitRefuse(previous, viewModel);
  }

  void _announceDisplayState(DisplayState displayState) {
    final previous = _lastDisplayState;
    _lastDisplayState = displayState;
    if (previous == null || previous == displayState) return;
    final message = switch (displayState) {
      DisplayState.FAILURE => Strings.miscellaneousErrorRetry,
      DisplayState.LOADING => Strings.orientationFavorisLoadingA11y,
      DisplayState.CONTENT || DisplayState.EMPTY => null,
    };
    if (message != null) A11yUtils.announce(message);
  }

  void _onRetrait(OrientationFavorisViewModel previous, OrientationFavorisViewModel viewModel) {
    final retire = viewModel.dernierRetire;
    if (retire == null || retire == previous.dernierRetire) return;
    A11yUtils.announce(Strings.orientationFavoriRetire(retire));
    _focusNeighbour(previous.metiers, viewModel.metiers);
  }

  void _focusNeighbour(List<OrientationMetierViewModel> before, List<OrientationMetierViewModel> after) {
    final removedIndex = before.indexWhere((metier) => after.every((other) => other.codeRome != metier.codeRome));
    if (removedIndex == -1) return;
    if (after.isEmpty) {
      _titleKey.requestFocusDelayed();
      return;
    }
    final neighbour = after[min(removedIndex, after.length - 1)];
    _tileKey(neighbour).requestFocusDelayed();
  }

  void _onRetraitRefuse(OrientationFavorisViewModel previous, OrientationFavorisViewModel viewModel) {
    final refuse = viewModel.dernierRetraitRefuse;
    if (refuse == null || refuse == previous.dernierRetraitRefuse || !mounted) return;
    showSnackBarWithApiError(context, Strings.orientationFavoriRetraitRefuse(refuse));
  }

  GlobalKey _tileKey(OrientationMetierViewModel metier) => _tileKeys.putIfAbsent(metier.codeRome, GlobalKey.new);

  Widget _scaffold(BuildContext context, OrientationFavorisViewModel viewModel) {
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      appBar: const BackAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_base, vertical: Margins.spacing_s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AutoFocusA11y(
                key: _titleKey,
                child: Semantics(
                  headingLevel: 1,
                  child: Text(
                    Strings.orientationFavorisTitre,
                    style: DsfrTextStyle.headline3(color: DsfrColorDecisions.textTitleGrey(context)),
                  ),
                ),
              ),
              const SizedBox(height: Margins.spacing_base),
              switch (viewModel.displayState) {
                DisplayState.CONTENT => _liste(context, viewModel),
                DisplayState.EMPTY => _aucunFavori(viewModel),
                DisplayState.FAILURE => AutoFocusA11y(child: Retry(Strings.miscellaneousErrorRetry, viewModel.retry)),
                DisplayState.LOADING => const Center(
                  child: CircularProgressIndicator(semanticsLabel: Strings.orientationFavorisLoadingA11y),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _aucunFavori(OrientationFavorisViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [..._bandeau(viewModel), const OrientationAucunFavoriContent()],
    );
  }

  List<Widget> _bandeau(OrientationFavorisViewModel viewModel) {
    final retire = viewModel.dernierRetire;
    if (retire == null) return [];
    return [
      DsfrAlert(
        type: DsfrAlertType.success,
        title: Strings.orientationFavoriRetire(retire),
        semanticCloseLabel: Strings.close,
        onClose: () {
          viewModel.fermerBandeau();
          _titleKey.requestFocusDelayed();
        },
      ),
      const SizedBox(height: Margins.spacing_base),
    ];
  }

  Widget _liste(BuildContext context, OrientationFavorisViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._bandeau(viewModel),
        for (final metier in viewModel.metiers) ...[
          OrientationMetierTile(
            key: ValueKey(metier.codeRome),
            semanticsKey: _tileKey(metier),
            metier: metier,
            onTap: () => Navigator.of(context).push(OrientationMetierDetailPage.consultationRoute(metier)),
            trailing: Semantics(
              container: true,
              button: true,
              label: Strings.orientationFavoriRetirerA11y(metier.libelle),
              onTap: () => viewModel.retirer(metier.codeRome),
              excludeSemantics: true,
              child: Material(
                type: MaterialType.transparency,
                child: TertiaryIconButton(
                  icon: DsfrIcons.healthHeartFill,
                  iconColor: DsfrColorDecisions.textTitleBlueFrance(context),
                  onTap: () => viewModel.retirer(metier.codeRome),
                ),
              ),
            ),
          ),
          const SizedBox(height: Margins.spacing_s),
        ],
        const SizedBox(height: Margins.spacing_s),
        DsfrButton(
          label: Strings.orientationFavorisModifierCentresInteret,
          variant: DsfrButtonVariant.secondary,
          size: DsfrComponentSize.lg,
          onPressed: () => Navigator.of(context).push(OrientationQuestionsPage.route()),
        ),
      ],
    );
  }
}
