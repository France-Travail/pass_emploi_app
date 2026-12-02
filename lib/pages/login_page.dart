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
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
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
    // POC : 1jeune1solution, hors rattachement d'un compte invité, ouvre sur « Tu commences comment ? ».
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
                    style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 24 / 16),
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

/// POC « Tu commences comment ? » (maquette Figma U2) : le jeune dit s'il a un conseiller. « J'ai un conseiller » ouvre
/// la fenêtre du bas « Choisis ton organisme » ; « Je n'ai pas de conseiller » crée le compte invité, comme
/// « C'est parti, sans compte » avant. Sous les boutons, ce que la maquette ne montre pas reste : erreurs de connexion,
/// informations légales et mention d'accessibilité. Le triple appui du mode démo est sur le titre.
class _PocScaffold extends StatelessWidget {
  final LoginPageViewModel viewModel;

  const _PocScaffold(this.viewModel);

  @override
  Widget build(BuildContext context) {
    final hautDeLEcran = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const PocFormeHautDroite(PocDeco.formeVerteGrande),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(24, hautDeLEcran + 8, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _ModeDemoTripleTap(
                              child: PocTitreSurligne(
                                debut: PocOnboardingTextes.connexionDebut,
                                surligne: PocOnboardingTextes.connexionSurligne,
                              ),
                            ),
                            const SizedBox(height: 20),
                            PocIllustrationDecoree(
                              formePetite: PocDeco.formeRosePetite,
                              illustration: PocCartesSuggestions(
                                suggestions: [
                                  PocSuggestionIllustree(
                                    '🚗',
                                    DsfrColors.yellowTournesol975,
                                    PocOnboardingTextes.connexionCarte1,
                                  ),
                                  PocSuggestionIllustree('💼', DsfrColors.info950, PocOnboardingTextes.connexionCarte2),
                                  PocSuggestionIllustree(
                                    '🔎',
                                    DsfrColors.greenEmeraude975,
                                    PocOnboardingTextes.connexionCarte3,
                                  ),
                                ],
                              ),
                            ),
                            // Place des points et de la vague, sous les cartes.
                            const SizedBox(height: 56),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LoginPageRemoteMessageCard(),
                            Semantics(
                              headingLevel: 2,
                              child: Text(
                                PocOnboardingTextes.connexionChoixTitre,
                                style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context))
                                    .copyWith(height: 28 / 20),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              PocOnboardingTextes.connexionChoixDescription,
                              style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))
                                  .copyWith(height: 24 / 16),
                            ),
                            const SizedBox(height: 12),
                            if (viewModel.withLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: Margins.spacing_m),
                                child: Center(child: CircularProgressIndicator()),
                              )
                            else ...[
                              DsfrButton(
                                label: PocOnboardingTextes.connexionAvecConseiller,
                                variant: DsfrButtonVariant.primary,
                                size: DsfrComponentSize.lg,
                                onPressed: () => _ChoixOrganisme.show(context, viewModel),
                              ),
                              const SizedBox(height: 12),
                              DsfrButton(
                                label: PocOnboardingTextes.connexionSansConseiller,
                                variant: DsfrButtonVariant.secondary,
                                size: DsfrComponentSize.lg,
                                onPressed: viewModel.onInviteLogin!,
                              ),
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
                    ],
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

/// Fenêtre du bas « Choisis ton organisme » (inspirée de la maquette A3) : les deux boutons d'organisme de la page de
/// connexion. Elle se ferme avant d'ouvrir la page d'authentification : les erreurs s'affichent sur la page.
class _ChoixOrganisme extends StatelessWidget {
  const _ChoixOrganisme(this.viewModel);

  final LoginPageViewModel viewModel;

  static Future<void> show(BuildContext context, LoginPageViewModel viewModel) {
    return showModalBottomSheet<void>(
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
          child: _ChoixOrganisme(viewModel),
        ),
      ),
    );
  }

  void _choisir(BuildContext context, VoidCallback connexion) {
    Navigator.of(context).pop();
    connexion();
  }

  @override
  Widget build(BuildContext context) {
    final onMissionLocaleLogin = viewModel.onMissionLocaleLogin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A11y : le titre est un en-tête et reçoit le focus du lecteur d'écran à l'ouverture.
        AutoFocusA11y(
          child: Semantics(
            headingLevel: 1,
            child: Text(
              PocOnboardingTextes.organismeTitre,
              style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context))
                  .copyWith(height: 28 / 20),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          PocOnboardingTextes.organismeDescription,
          style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)).copyWith(height: 24 / 16),
        ),
        const SizedBox(height: Margins.spacing_base),
        _OrganismButton(
          label: Strings.loginBottomSeetFranceTravailButton,
          logo: Drawables.franceTravailLogoTitle,
          url: viewModel.authenticationUrl,
          onPressed: () => _choisir(context, viewModel.onFranceTravailLogin),
        ),
        if (onMissionLocaleLogin != null) ...[
          const SizedBox(height: Margins.spacing_base),
          _OrganismButton(
            label: Strings.loginBottomSeetMissionLocaleButton,
            logo: Drawables.missionLocaleLogoTitle,
            url: viewModel.authenticationUrl,
            onPressed: () => _choisir(context, onMissionLocaleLogin),
          ),
        ],
        const SizedBox(height: Margins.spacing_base),
      ],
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
  });

  final String label;
  final String logo;
  final String? url;
  final VoidCallback onPressed;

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
    return ExternalLinkSemantics(
      label: label,
      url: widget.url,
      onTap: widget.onPressed,
      child: DsfrFocusWidget(
        isFocused: _focused,
        child: Material(
          color: DsfrColorDecisions.backgroundDefaultGrey(context),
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
                        style: DsfrTextStyle.bodyLgMedium(color: textColor),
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
