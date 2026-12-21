import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_actions.dart';
import 'package:pass_emploi_app/pages/onboarding_benefit_illustrations.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/media_sizes.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/utils/context_extensions.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/scroll_to_top_on_a11y_focus.dart';
import 'package:pass_emploi_app/widgets/dsfr/bloc_marque.dart';
import 'package:pass_emploi_app/widgets/onboarding/onboarding_background.dart';

const double _maxContentWidth = 480;
const double _maxSplitWidth = 920;

class FirstLaunchOnboardingPage extends StatefulWidget {
  @override
  State<FirstLaunchOnboardingPage> createState() => _FirstLaunchOnboardingPageState();
}

class _FirstLaunchOnboardingPageState extends State<FirstLaunchOnboardingPage> {
  bool _firstScreen = true;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Tracker(
      tracking: AnalyticsScreenNames.onboardingFirstLaunch,
      child: Theme(
        data: isDarkMode ? PassEmploiTheme.darkData : PassEmploiTheme.data,
        child: AnimatedSwitcher(
          // TalkBack doit voir le titre de la première page dès la disparition du bouton de bienvenue.
          duration: MediaQuery.accessibleNavigationOf(context) || MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AnimationDurations.medium,
          layoutBuilder: (current, previous) => Stack(
            children: [
              ...previous.map((child) => ExcludeSemantics(child: child)),
              ?current,
            ],
          ),
          child: _firstScreen
              ? _FirstScreen(
                  onStart: () => setState(() => _firstScreen = false),
                )
              : _PageViewScreen(),
        ),
      ),
    );
  }
}

class _FirstScreen extends StatelessWidget {
  final VoidCallback onStart;

  const _FirstScreen({required this.onStart});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isTablet = size.shortestSide >= MediaSizes.width_m;
    final useSplitLayout = isTablet && size.width > size.height;
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Margins.spacing_m),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BlocMarque(),
              ),
            ),
            Expanded(
              child: useSplitLayout
                  ? _FirstScreenSplit(onStart: onStart)
                  : _FirstScreenStacked(onStart: onStart, isTablet: isTablet),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirstScreenStacked extends StatelessWidget {
  const _FirstScreenStacked({required this.onStart, required this.isTablet});

  final VoidCallback onStart;
  final bool isTablet;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: Margins.spacing_m),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _maxContentWidth,
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  mainAxisAlignment: isTablet ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FirstScreenIntro(),
                    _ContinueButton(onPressed: onStart),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FirstScreenSplit extends StatelessWidget {
  const _FirstScreenSplit({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Margins.spacing_m,
        vertical: Margins.spacing_m,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxSplitWidth),
          child: Row(
            children: [
              const Expanded(child: _WelcomeIllustration()),
              const SizedBox(width: Margins.spacing_xl),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _WelcomeTitle(),
                            const SizedBox(height: 12),
                            const _FirstScreenCopy(),
                            const SizedBox(height: Margins.spacing_l),
                            _ContinueButton(onPressed: onStart),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FirstScreenIntro extends StatelessWidget {
  const _FirstScreenIntro();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: Margins.spacing_base),
        _WelcomeIllustration(),
        SizedBox(height: 18),
        _WelcomeTitle(),
        SizedBox(height: 12),
        _FirstScreenCopy(),
      ],
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: Image(
        image: AssetImage(
          'assets/illustrations/onboarding_1jeune1solution.png',
        ),
        fit: BoxFit.fitWidth,
      ),
    );
  }
}

class _WelcomeTitle extends StatelessWidget {
  const _WelcomeTitle();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      headingLevel: 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (Theme.of(context).brightness == Brightness.light)
            Positioned(
              left: -3,
              bottom: -16,
              right: 0,
              child: Transform.rotate(
                angle: -5 * math.pi / 180,
                child: ExcludeSemantics(
                  child: SvgPicture.asset('assets/splash_zigzag_cej.svg'),
                ),
              ),
            ),
          Text(
            Strings.firstLaunchOnboardingTitle,
            style: DsfrTextStyle.displaySm(color: DsfrColorDecisions.textTitleGrey(context)).copyWith(height: 56 / 48),
          ),
        ],
      ),
    );
  }
}

class _FirstScreenCopy extends StatelessWidget {
  const _FirstScreenCopy();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Strings.firstLaunchOnboardingTagline,
          style: DsfrTextStyle.headline5(
            color: DsfrColorDecisions.textDefaultGrey(context),
          ).copyWith(height: 28 / 20),
        ),
        const SizedBox(height: 12),
        Text(
          Strings.firstLaunchOnboardingDescription,
          style: DsfrTextStyle.bodyMd(
            color: DsfrColorDecisions.textDefaultGrey(context),
          ).copyWith(height: 24 / 16),
        ),
      ],
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: Margins.spacing_m,
        bottom: Margins.spacing_m,
      ),
      child: DsfrButton(
        label: Strings.continueLabel,
        variant: DsfrButtonVariant.primary,
        size: DsfrComponentSize.lg,
        onPressed: onPressed,
      ),
    );
  }
}

enum _Benefit {
  actions(
    Strings.onboardingActionsTitle,
    Strings.onboardingActionsHighlight,
    Strings.onboardingActionsDescription,
    OnboardingActions(),
  ),
  aides(
    Strings.onboardingAidesTitle,
    Strings.onboardingAidesHighlight,
    Strings.onboardingAidesDescription,
    OnboardingAides(),
  ),
  offres(
    Strings.onboardingOffresTitle,
    Strings.onboardingOffresHighlight,
    Strings.onboardingOffresDescription,
    OnboardingOffres(),
  ),
  conseiller(
    Strings.onboardingConseillerTitle,
    Strings.onboardingConseillerHighlight,
    Strings.onboardingConseillerDescription,
    OnboardingConseiller(),
  );

  const _Benefit(this.title, this.highlight, this.description, this.illustration);

  final String title;
  final String highlight;
  final String description;
  final Widget illustration;
}

class _PageViewScreen extends StatefulWidget {
  @override
  State<_PageViewScreen> createState() => _PageViewScreenState();
}

class _PageViewScreenState extends State<_PageViewScreen> {
  final _pageController = PageController();
  _Benefit _current = _Benefit.actions;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onContinue() {
    if (_pageController.position.isScrollingNotifier.value) return;
    if (_current == _Benefit.values.last) {
      context.dispatch(FirstLaunchOnboardingFinishAction());
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(_current.index + 1);
    } else {
      _pageController.nextPage(duration: AnimationDurations.medium, curve: Curves.fastEaseInToSlowEaseOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tablet = MediaQuery.sizeOf(context).width >= 760 && MediaQuery.textScalerOf(context).scale(16) <= 20;
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      body: SafeArea(
        child: OnboardingBackground(
          tablet: tablet,
          inverted: _current.index.isOdd,
          simplified: _current == _Benefit.offres,
          low: _current == _Benefit.conseiller,
          footerClearance: _current == _Benefit.conseiller ? 112 : 180,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(tablet ? 64 : 24, tablet ? 20 : 8, 24, 0),
                child: Semantics(
                  headingLevel: 1,
                  onDidGainAccessibilityFocus: () => scrollScreenToTopForA11y(context),
                  child: Text(
                    Strings.onboardingService,
                    semanticsLabel: Strings.splashAppName,
                    textAlign: tablet ? TextAlign.start : TextAlign.center,
                    style: DsfrTextStyle.headline2(color: DsfrColorDecisions.textTitleGrey(context))
                        .copyWith(fontSize: tablet ? 32 : 28, height: 36 / 28),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _Benefit.values.length,
                  onPageChanged: (index) => setState(() => _current = _Benefit.values[index]),
                  itemBuilder: (_, index) {
                    final benefit = _Benefit.values[index];
                    final active = benefit == _current;
                    return ExcludeSemantics(
                      excluding: !active,
                      child: ExcludeFocus(
                        excluding: !active,
                        child: _BenefitPage(
                          benefit: benefit,
                          tablet: tablet,
                          active: active,
                          onContinue: _onContinue,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BenefitPage extends StatelessWidget {
  const _BenefitPage({required this.benefit, required this.tablet, required this.active, required this.onContinue});

  final _Benefit benefit;
  final bool tablet;
  final bool active;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final descriptionInHero = tablet || benefit == _Benefit.conseiller;
    final description = Text(
      benefit.description,
      style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context))
          .copyWith(fontSize: tablet ? 18 : 16, height: 1.5),
    );
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AutoFocusA11y(
          key: ValueKey(active),
          enabled: active,
          duration: AnimationDurations.slow,
          child: OnboardingTitle(title: benefit.title, highlight: benefit.highlight, tablet: tablet),
        ),
        if (descriptionInHero) ...[
          SizedBox(height: tablet ? 24 : 12),
          description,
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight, maxWidth: tablet ? 940 : _maxContentWidth),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox.shrink(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(tablet ? 64 : 24, 8, tablet ? 64 : 24, 24),
                    child: tablet
                        ? Row(
                            children: [
                              Expanded(child: Center(child: intro)),
                              const SizedBox(width: 32),
                              Expanded(child: benefit.illustration),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [intro, const SizedBox(height: 20), benefit.illustration],
                          ),
                  ),
                  ColoredBox(
                    color: DsfrColorDecisions.backgroundDefaultGrey(context),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(20, 8, 20, tablet ? 40 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!descriptionInHero) ...[description, const SizedBox(height: 12)],
                          _CarouselStepperIndicator(currentPage: benefit.index),
                          SizedBox(height: tablet ? 20 : 12),
                          if (tablet) Center(child: SizedBox(width: 320, child: _button())) else _button(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _button() => DsfrButton(
    label: Strings.continueLabel,
    variant: DsfrButtonVariant.primary,
    size: DsfrComponentSize.lg,
    onPressed: onContinue,
  );
}

class _CarouselStepperIndicator extends StatelessWidget {
  final int currentPage;

  const _CarouselStepperIndicator({required this.currentPage});

  @override
  Widget build(BuildContext context) {
    final color = DsfrColorDecisions.backgroundActionHighBlueFrance(context);
    return Semantics(
      label: Strings.onboardingPage(currentPage + 1, _Benefit.values.length),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_Benefit.values.length, (index) {
          final active = index == currentPage;
          return Container(
            width: active ? 24 : 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: Margins.spacing_xs),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: active ? color : color.withValues(alpha: .5),
            ),
          );
        }),
      ),
    );
  }
}
