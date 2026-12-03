import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/mode_demo/explication_page_mode_demo.dart';
import 'package:pass_emploi_app/features/reprise_compte_invite/reprise_compte_invite_actions.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_textes.dart';
import 'package:pass_emploi_app/poc_onboarding/poc_onboarding_widgets.dart';
import 'package:pass_emploi_app/presentation/login_page_view_model.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/app_colors.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/utils/launcher_utils.dart';
import 'package:pass_emploi_app/utils/pass_emploi_matomo_tracker.dart';
import 'package:pass_emploi_app/widgets/a11y/expandable_header_semantics.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/drawables/app_logo.dart';
import 'package:pass_emploi_app/widgets/drawables/cej_wordmark.dart';
import 'package:pass_emploi_app/widgets/dsfr/bloc_marque.dart';
import 'package:pass_emploi_app/widgets/login_page_remote_message.dart';

class LoginPage extends StatelessWidget {
  final bool repriseCompteInvite;

  const LoginPage({super.key, this.repriseCompteInvite = false});

  static MaterialPageRoute<void> repriseCompteInviteMaterialPageRoute() {
    return MaterialPageRoute(builder: (context) => const LoginPage(repriseCompteInvite: true));
  }

  @override
  Widget build(BuildContext context) {
    return Tracker(
      tracking: repriseCompteInvite ? AnalyticsScreenNames.repriseCompteInvite : AnalyticsScreenNames.login,
      child: StoreConnector<AppState, LoginPageViewModel>(
        converter: (store) => LoginPageViewModel.create(store, repriseCompteInvite: repriseCompteInvite),
        builder: (context, viewModel) => _Scaffold(viewModel),
        onWillChange: _onWillChange,
        onDispose: repriseCompteInvite ? (store) => store.dispatch(RepriseCompteInviteResetAction()) : null,
        distinct: true,
      ),
    );
  }

  void _onWillChange(LoginPageViewModel? previousVM, LoginPageViewModel newVM) {
    final bool isAfterWebAuthPage = previousVM?.withLoading == true && newVM.withLoading == false;
    if (!isAfterWebAuthPage) return;
    if (newVM.withWrongDeviceClockMessage || newVM.technicalErrorMessage != null) {
      _trackLoginResult(successful: false);
    } else {
      _trackLoginResult(successful: true);
    }
  }

  void _trackLoginResult({required bool successful}) {
    PassEmploiMatomoTracker.instance.trackEvent(
      eventCategory: AnalyticsEventNames.webAuthPageEventCategory,
      action: successful ? AnalyticsEventNames.webAuthPageSuccessAction : AnalyticsEventNames.webAuthPageErrorAction,
    );
  }
}

class _Scaffold extends StatelessWidget {
  final LoginPageViewModel viewModel;

  const _Scaffold(this.viewModel);

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    // POC : 1jeune1solution, hors rattachement d'un compte invité, ouvre sur la page de connexion de la maquette.
    if (viewModel.withInviteButton && viewModel.onInviteLogin != null) {
      return Theme(
        data: isDarkMode ? PassEmploiTheme.darkData : PassEmploiTheme.data,
        child: _PocScaffold(viewModel),
      );
    }
    return Theme(
      data: isDarkMode ? PassEmploiTheme.darkData : PassEmploiTheme.data,
      child: Scaffold(
        backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
        appBar: viewModel.withBackButton ? const BackAppBar() : null,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BlocMarque(),
                ),
                const SizedBox(height: Margins.spacing_s),
                _ModeDemoTripleTap(
                  child: Center(
                    child: viewModel.withThemedAppLogo
                        ? AppLogo(
                            width: 120,
                            excludeFromSemantics: false,
                            color: AppColors.primary,
                          )
                        : const CejWordmark(),
                  ),
                ),
                const SizedBox(height: Margins.spacing_l),
                Semantics(
                  headingLevel: 1,
                  child: Text(
                    viewModel.title,
                    // 1jeune1solution : « Choisis un compte » en titre DSFR h4 (22 px) ; pass emploi garde le h2 (28 px).
                    style: viewModel.withOrganismChoice
                        ? DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context))
                              .copyWith(height: 28 / 22)
                        : DsfrTextStyle.headline2(color: DsfrColorDecisions.textTitleGrey(context)),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (viewModel.subtitle != null) ...[
                  const SizedBox(height: Margins.spacing_s),
                  Text(
                    viewModel.subtitle!,
                    style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: Margins.spacing_base),
                Text(
                  viewModel.description,
                  style: viewModel.withOrganismChoice
                      ? DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16)
                      : DsfrTextStyle.bodySm(color: DsfrColorDecisions.textTitleGrey(context)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Margins.spacing_base),
                LoginPageRemoteMessageCard(),
                if (viewModel.withLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: Margins.spacing_m),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  _OrganismButton(
                    label: Strings.loginBottomSeetFranceTravailButton,
                    logo: Drawables.franceTravailLogoTitle,
                    url: viewModel.authenticationUrl,
                    onPressed: viewModel.onFranceTravailLogin,
                  ),
                  if (viewModel.onMissionLocaleLogin != null) ...[
                    const SizedBox(height: Margins.spacing_base),
                    _OrganismButton(
                      label: Strings.loginBottomSeetMissionLocaleButton,
                      logo: Drawables.missionLocaleLogoTitle,
                      url: viewModel.authenticationUrl,
                      onPressed: viewModel.onMissionLocaleLogin!,
                    ),
                  ],
                ],
                if (viewModel.technicalErrorMessage != null) ...[
                  const SizedBox(height: Margins.spacing_m),
                  _GenericError(viewModel.technicalErrorMessage!, viewModel.genericErrorDescription),
                ],
                if (viewModel.withTooManyRequestsMessage) ...[
                  const SizedBox(height: Margins.spacing_m),
                  _ErrorBanner(title: Strings.tooManyRequestsTitle, description: Strings.tooManyRequestsDescription),
                ],
                if (viewModel.withWrongDeviceClockMessage) ...[
                  const SizedBox(height: Margins.spacing_m),
                  _ErrorBanner(
                    title: Strings.loginWrongDeviceClockError,
                    description: Strings.loginWrongDeviceClockErrorDescription,
                  ),
                ],
                if (viewModel.withInviteButton && viewModel.onInviteLogin != null) ...[
                  const SizedBox(height: Margins.spacing_l),
                  Divider(height: 1, color: DsfrColors.blueFrance950),
                  const SizedBox(height: Margins.spacing_base),
                  Text(
                    Strings.loginNoAccountLabel,
                    style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                        .copyWith(height: 24 / 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Margins.spacing_base),
                  DsfrButton(
                    label: Strings.loginInviteActionCta,
                    variant: DsfrButtonVariant.secondary,
                    size: DsfrComponentSize.lg,
                    icon: DsfrIcons.systemArrowRightLine,
                    iconLocation: DsfrButtonIconLocation.right,
                    onPressed: viewModel.onInviteLogin!,
                  ),
                ],
                const SizedBox(height: Margins.spacing_l),
                _InformationsLegales(),
                const SizedBox(height: Margins.spacing_m),
                Text(
                  viewModel.accessibilityLevelLabel,
                  textAlign: TextAlign.center,
                  style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textDefaultGrey(context)),
                ),
                const SizedBox(height: Margins.spacing_xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// POC : page de connexion « classique » de la maquette Figma POC-DSFR (« L - Login · Choisis un compte », 411:18546),
/// à la place de « Tu commences comment ? » : les boutons France Travail et Mission Locale sont sur la page, et
/// « C'est parti, sans compte » crée le compte invité. Le triple appui du mode démo est sur le logo, comme sur main.
/// Les formes décoratives ne passent jamais sous un texte : la page garde sous son contenu la place de la forme rose.
class _PocScaffold extends StatelessWidget {
  final LoginPageViewModel viewModel;

  const _PocScaffold(this.viewModel);

  // Écart entre les blocs de la maquette.
  static const double _ecart = 16;

  // Place libre de la maquette sous la mention d'accessibilité, où se pose la forme rose.
  static const double _placeDeLaFormeDuBas = 120;

  @override
  Widget build(BuildContext context) {
    final marges = MediaQuery.paddingOf(context);
    final onMissionLocaleLogin = viewModel.onMissionLocaleLogin;
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      body: LayoutBuilder(
        builder: (context, contraintes) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: contraintes.maxHeight),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Formes de la maquette (390 × 844, barre d'état comprise), comptées depuis le bord de l'écran.
                const Positioned(right: -90, top: -70, child: PocDecoImage(PocDeco.formeVerteGrande)),
                Positioned(right: 18, top: marges.top + 106, child: const PocDecoImage(PocDeco.points)),
                const Positioned(right: -80, bottom: -6, child: PocDecoImage(PocDeco.formeRosePetite)),
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, marges.top, 16, marges.bottom + _placeDeLaFormeDuBas),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Align(alignment: Alignment.centerLeft, child: BlocMarque()),
                          const SizedBox(height: _ecart),
                          const _ModeDemoTripleTap(child: Center(child: PocLogoMarque())),
                          const SizedBox(height: _ecart),
                          Semantics(
                            headingLevel: 1,
                            child: Text(
                              PocOnboardingTextes.connexionTitre,
                              style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context))
                                  .copyWith(height: 28 / 22),
                            ),
                          ),
                          const SizedBox(height: _ecart),
                          Text(
                            viewModel.description,
                            style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context))
                                .copyWith(height: 24 / 16),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: _ecart),
                          LoginPageRemoteMessageCard(),
                          if (viewModel.withLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: Margins.spacing_m),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else ...[
                            _OrganismButton(
                              label: Strings.loginBottomSeetFranceTravailButton,
                              logo: Drawables.franceTravailLogoTitle,
                              url: viewModel.authenticationUrl,
                              onPressed: viewModel.onFranceTravailLogin,
                              commeLaMaquettePoc: true,
                            ),
                            if (onMissionLocaleLogin != null) ...[
                              const SizedBox(height: _ecart),
                              _OrganismButton(
                                label: Strings.loginBottomSeetMissionLocaleButton,
                                logo: Drawables.missionLocaleLogoTitle,
                                url: viewModel.authenticationUrl,
                                onPressed: onMissionLocaleLogin,
                                commeLaMaquettePoc: true,
                              ),
                            ],
                          ],
                          if (viewModel.technicalErrorMessage != null) ...[
                            const SizedBox(height: Margins.spacing_m),
                            _GenericError(viewModel.technicalErrorMessage!, viewModel.genericErrorDescription),
                          ],
                          if (viewModel.withTooManyRequestsMessage) ...[
                            const SizedBox(height: Margins.spacing_m),
                            _ErrorBanner(
                              title: Strings.tooManyRequestsTitle,
                              description: Strings.tooManyRequestsDescription,
                            ),
                          ],
                          if (viewModel.withWrongDeviceClockMessage) ...[
                            const SizedBox(height: Margins.spacing_m),
                            _ErrorBanner(
                              title: Strings.loginWrongDeviceClockError,
                              description: Strings.loginWrongDeviceClockErrorDescription,
                            ),
                          ],
                          const SizedBox(height: _ecart),
                          Divider(height: 1, color: DsfrColors.blueFrance950),
                          const SizedBox(height: _ecart),
                          Text(
                            Strings.loginNoAccountLabel,
                            style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context))
                                .copyWith(height: 24 / 16),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: _ecart),
                          DsfrButton(
                            label: Strings.loginInviteActionCta,
                            variant: DsfrButtonVariant.secondary,
                            size: DsfrComponentSize.lg,
                            icon: DsfrIcons.systemArrowRightLine,
                            iconLocation: DsfrButtonIconLocation.right,
                            onPressed: viewModel.onInviteLogin!,
                          ),
                          const SizedBox(height: _ecart),
                          _InformationsLegales(),
                          const SizedBox(height: _ecart),
                          Text(
                            viewModel.accessibilityLevelLabel,
                            textAlign: TextAlign.center,
                            style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textDefaultGrey(context))
                                .copyWith(height: 24 / 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeDemoTripleTap extends StatefulWidget {
  const _ModeDemoTripleTap({required this.child});

  final Widget child;

  @override
  State<_ModeDemoTripleTap> createState() => _ModeDemoTripleTapState();
}

class _ModeDemoTripleTapState extends State<_ModeDemoTripleTap> {
  static const int _requiredTaps = 3;
  static const Duration _maxDelayBetweenTaps = Duration(milliseconds: 400);

  int _tapCount = 0;
  DateTime? _lastTapAt;

  void _onTap() {
    final now = clock.now();
    final lastTapAt = _lastTapAt;
    final isSameSequence = lastTapAt != null && now.difference(lastTapAt) <= _maxDelayBetweenTaps;
    _tapCount = isSameSequence ? _tapCount + 1 : 1;
    _lastTapAt = now;
    if (_tapCount < _requiredTaps) return;

    _tapCount = 0;
    _lastTapAt = null;
    Navigator.push(context, ExplicationModeDemoPage.materialPageRoute());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      excludeFromSemantics: true,
      child: widget.child,
    );
  }
}

class _OrganismButton extends StatefulWidget {
  const _OrganismButton({
    required this.label,
    required this.logo,
    required this.url,
    required this.onPressed,
    this.commeLaMaquettePoc = false,
  });

  final String label;
  final String logo;
  final String? url;
  final VoidCallback onPressed;

  /// POC (maquette « L - Login · Choisis un compte ») : ombre portée et libellé en Marianne normale (18 / 28).
  final bool commeLaMaquettePoc;

  @override
  State<_OrganismButton> createState() => _OrganismButtonState();
}

class _OrganismButtonState extends State<_OrganismButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final logo = widget.logo;
    final borderColor = DsfrColorDecisions.borderActionHighBlueFrance(context);
    final textColor = DsfrColorDecisions.textActionHighBlueFrance(context);
    final fond = DsfrColorDecisions.backgroundDefaultGrey(context);
    final commeLaMaquettePoc = widget.commeLaMaquettePoc;
    return ExternalLinkSemantics(
      label: label,
      url: widget.url,
      onTap: widget.onPressed,
      child: DsfrFocusWidget(
        isFocused: _focused,
        // L'ombre est sous le Material : l'effet d'appui reste visible.
        child: DecoratedBox(
          decoration: BoxDecoration(color: fond, boxShadow: commeLaMaquettePoc ? const [PocOmbre.carte] : null),
          child: Material(
            color: fond,
            child: InkWell(
              onTap: widget.onPressed,
              focusColor: DsfrColorDecisions.backgroundTransparent(context),
              onFocusChange: (focused) => setState(() => _focused = focused),
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 68),
                  decoration: BoxDecoration(
                    border: Border.all(color: borderColor),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(logo, width: 48, height: 48, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: Margins.spacing_s),
                      Flexible(
                        child: Text(
                          label,
                          style: commeLaMaquettePoc
                              ? DsfrTextStyle.bodyLg(color: textColor).copyWith(height: 28 / 18)
                              : DsfrTextStyle.bodyLgMedium(color: textColor),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InformationsLegales extends StatefulWidget {
  @override
  State<_InformationsLegales> createState() => _InformationsLegalesState();
}

class _InformationsLegalesState extends State<_InformationsLegales> {
  bool _isExpanded = false;
  bool _focused = false;

  void _toggle() => setState(() => _isExpanded = !_isExpanded);

  @override
  Widget build(BuildContext context) {
    const divider = DsfrDivider();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        divider,
        ExpandableHeaderSemantics(
          label: Strings.legalInformation,
          expanded: _isExpanded,
          onTap: _toggle,
          child: DsfrFocusWidget(
            isFocused: _focused,
            child: InkWell(
              onTap: _toggle,
              focusColor: DsfrColorDecisions.backgroundTransparent(context),
              onFocusChange: (focused) => setState(() => _focused = focused),
              child: ColoredBox(
                color: _isExpanded
                    ? DsfrColorDecisions.backgroundActionLowBlueFrance(context)
                    : DsfrColorDecisions.backgroundTransparent(context),
                child: ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: DsfrSpacings.s3v),
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w),
                              child: Text(
                                Strings.legalInformation,
                                style: DsfrTextStyle.bodyMdMedium(
                                  color: DsfrColorDecisions.textActionHighBlueFrance(context),
                                ),
                              ),
                            ),
                          ),
                          AnimatedRotation(
                            turns: _isExpanded ? -0.5 : 0,
                            duration: Durations.short4,
                            child: Icon(
                              DsfrIcons.systemArrowDownSLine,
                              size: DsfrSpacings.s2w,
                              color: DsfrColorDecisions.textActionHighBlueFrance(context),
                            ),
                          ),
                          const SizedBox(width: DsfrSpacings.s2w),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: DsfrSpacings.s2w, bottom: DsfrSpacings.s3w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Link(Strings.legalNoticeLabel, Strings.legalNoticeUrl),
                const SizedBox(height: Margins.spacing_base),
                Link(Strings.privacyPolicyLabel, Strings.privacyPolicyUrl),
                const SizedBox(height: Margins.spacing_base),
                Link(Strings.termsOfServiceLabel, Strings.termsOfServiceUrl),
                const SizedBox(height: Margins.spacing_base),
                Link(Strings.accessibilityLevelLabel, Strings.accessibilityUrl),
              ],
            ),
          ),
          crossFadeState: _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: Durations.short4,
        ),
        divider,
      ],
    );
  }
}

class Link extends StatefulWidget {
  final String label;
  final String link;

  const Link(this.label, this.link, {super.key});

  @override
  State<Link> createState() => _LinkState();
}

class _LinkState extends State<Link> {
  bool _focused = false;

  void _open() {
    PassEmploiMatomoTracker.instance.trackOutlink(widget.link);
    launchExternalUrl(widget.link);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    return ExternalLinkSemantics(
      label: label,
      url: widget.link,
      onTap: _open,
      child: DsfrFocusWidget(
        isFocused: _focused,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _open,
            focusColor: DsfrColorDecisions.backgroundTransparent(context),
            onFocusChange: (focused) => setState(() => _focused = focused),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Icon(
                    DsfrIcons.systemExternalLinkLine,
                    color: DsfrColorDecisions.textActionHighBlueFrance(context),
                    size: 16,
                  ),
                ),
                const SizedBox(width: Margins.spacing_xs),
                Text(
                  label,
                  style: DsfrTextStyle.bodySmMedium(color: DsfrColorDecisions.textActionHighBlueFrance(context))
                      .copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: DsfrColorDecisions.textActionHighBlueFrance(context),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GenericError extends StatelessWidget {
  final String technicalErrorMessage;
  final String description;

  const _GenericError(this.technicalErrorMessage, this.description);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      child: _ErrorBanner(title: Strings.loginGenericError, description: description),
      onDoubleTap: () => showDialog(context: context, builder: (context) => _ErrorInfoDialog(technicalErrorMessage)),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String title;
  final String description;

  const _ErrorBanner({required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    return DsfrAlert(
      type: DsfrAlertType.error,
      title: title,
      description: DsfrAlertDescriptionText(description),
    );
  }
}

class _ErrorInfoDialog extends StatelessWidget {
  final String message;

  const _ErrorInfoDialog(this.message);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Erreur technique'),
      content: Text(message),
      actions: [TextButton(child: Text(Strings.close), onPressed: () => Navigator.of(context).pop())],
    );
  }
}
