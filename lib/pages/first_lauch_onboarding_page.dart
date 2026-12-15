import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/analytics/tracker.dart';
import 'package:pass_emploi_app/features/first_launch_onboarding/first_launch_onboarding_actions.dart';
import 'package:pass_emploi_app/ui/animation_durations.dart';
import 'package:pass_emploi_app/ui/dimens.dart';
import 'package:pass_emploi_app/ui/margins.dart';
import 'package:pass_emploi_app/ui/media_sizes.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/utils/context_extensions.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/dsfr/bloc_marque.dart';
import 'package:pass_emploi_app/widgets/dsfr/emoji_tile.dart';

const double _maxContentWidth = 480;
const double _maxSplitWidth = 920;

class FirstLaunchOnboardingPage extends StatefulWidget {
  @override
  State<FirstLaunchOnboardingPage> createState() =>
      _FirstLaunchOnboardingPageState();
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
          duration: AnimationDurations.medium,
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
                  mainAxisAlignment: isTablet
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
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
          Positioned(
            left: -3,
            top: 70,
            child: Transform.rotate(
              angle: -5 * math.pi / 180,
              child: ExcludeSemantics(
                child: SvgPicture.asset('assets/splash_zigzag_cej.svg'),
              ),
            ),
          ),
          Text(
            Strings.firstLaunchOnboardingTitle,
            style: DsfrTextStyle.displaySm(color: DsfrColors.grey50)
                .copyWith(height: 56 / 48),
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

class _PageViewScreen extends StatefulWidget {
  @override
  State<_PageViewScreen> createState() => _PageViewScreenState();
}

class _PageViewScreenState extends State<_PageViewScreen> {
  static const _pageCount = 3;

  final _pageController = PageController();
  final page2Key = GlobalKey();
  final page3Key = GlobalKey();
  int _currentPage = 0;
  final Map<int, double> _pageHeights = {};

  double get _pageViewHeight {
    if (_pageHeights.isEmpty) return 0;
    return _pageHeights.values.reduce((a, b) => a > b ? a : b);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageHeightChanged(int index, double height) {
    if (_pageHeights[index] == height) return;
    setState(() => _pageHeights[index] = height);
  }

  void _onContinue() {
    if (_currentPage < _pageCount - 1) {
      _pageController.next();
    } else {
      context.dispatch(FirstLaunchOnboardingFinishAction());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Align(
                  alignment: Alignment.center,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _maxContentWidth,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          headingLevel: 1,
                          child: Text(
                            Strings.splashAppName,
                            textAlign: TextAlign.center,
                            style: DsfrTextStyle.headline1(
                              color: DsfrColors.grey50,
                            ).copyWith(height: 40 / 32),
                          ),
                        ),
                        const SizedBox(height: Margins.spacing_base),
                        SizedBox(
                          height: _pageViewHeight,
                          child: PageView(
                            controller: _pageController,
                            onPageChanged: (value) {
                              setState(() => _currentPage = value);
                              if (value == 1) {
                                page2Key.requestFocusDelayed(
                                  duration: AnimationDurations.verySlow,
                                );
                              } else if (value == 2) {
                                page3Key.requestFocusDelayed(
                                  duration: AnimationDurations.verySlow,
                                );
                              }
                            },
                            children: [
                              _heightAwarePage(
                                index: 0,
                                child: _DiscoveryCard(
                                  emoji: '🎯',
                                  emojiBackground: DsfrColors.blueCumulus950,
                                  title:
                                      Strings.firstLaunchOnboardingCardTitle1,
                                  autoFocus: true,
                                  onContinue: _onContinue,
                                  interactive: _currentPage == 0,
                                ),
                              ),
                              _heightAwarePage(
                                index: 1,
                                child: _DiscoveryCard(
                                  emoji: '💼',
                                  emojiBackground: DsfrColors.greenEmeraude950,
                                  title:
                                      Strings.firstLaunchOnboardingCardTitle2,
                                  globalKey: page2Key,
                                  onContinue: _onContinue,
                                  interactive: _currentPage == 1,
                                ),
                              ),
                              _heightAwarePage(
                                index: 2,
                                child: _DiscoveryCard(
                                  emoji: '💬',
                                  emojiBackground: DsfrColors.purpleGlycine925,
                                  title:
                                      Strings.firstLaunchOnboardingCardTitle3,
                                  globalKey: page3Key,
                                  onContinue: _onContinue,
                                  interactive: _currentPage == 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Margins.spacing_base),
                        Semantics(
                          label: 'Page ${_currentPage + 1} sur $_pageCount',
                          excludeSemantics: true,
                          child: _CarouselStepperIndicator(
                            currentPage: _currentPage,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _heightAwarePage({required int index, required Widget child}) {
    return OverflowBox(
      alignment: Alignment.topCenter,
      minHeight: 0,
      maxHeight: double.infinity,
      child: _SizeReportingWidget(
        onSizeChange: (size) => _onPageHeightChanged(index, size.height),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Margins.spacing_xl,
            vertical: Margins.spacing_s,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _DiscoveryCard extends StatelessWidget {
  const _DiscoveryCard({
    required this.emoji,
    required this.emojiBackground,
    required this.title,
    required this.onContinue,
    required this.interactive,
    this.autoFocus = false,
    this.globalKey,
  });

  final String emoji;
  final Color emojiBackground;
  final String title;
  final VoidCallback onContinue;
  final bool interactive;
  final bool autoFocus;
  final GlobalKey? globalKey;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(Dimens.radius_base),
          topRight: Radius.circular(Dimens.radius_s),
        ),
        border: Border.all(
          color: DsfrColorDecisions.borderDefaultGrey(context),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29000012),
            offset: Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: Margins.spacing_base),
          Center(
            child: ExcludeSemantics(
              child: EmojiTile(
                emoji: emoji,
                backgroundColor: emojiBackground,
                size: 96,
                emojiSize: 46,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Margins.spacing_m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Builder(
                  builder: (context) {
                    final text = Semantics(
                      key: globalKey,
                      container: true,
                      child: Text(
                        title,
                        style: DsfrTextStyle.bodyMdBold(
                          color: DsfrColorDecisions.textDefaultGrey(context),
                        ).copyWith(height: 24 / 16),
                      ),
                    );
                    if (autoFocus) return AutoFocusA11y(child: text);
                    return text;
                  },
                ),
                const SizedBox(height: 12),
                ExcludeSemantics(
                  excluding: !interactive,
                  child: IgnorePointer(
                    ignoring: !interactive,
                    // DsfrButton ne crée pas son propre nœud : sans `container`, son rôle de bouton est
                    // absorbé par le nœud de la page du PageView, qui englobe alors la carte, et TalkBack
                    // lit « Continuer » avant le texte de la diapositive.
                    child: Semantics(
                      container: true,
                      child: DsfrButton(
                        label: Strings.continueLabel,
                        variant: DsfrButtonVariant.primary,
                        size: DsfrComponentSize.lg,
                        onPressed: onContinue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeReportingWidget extends StatefulWidget {
  const _SizeReportingWidget({required this.child, required this.onSizeChange});

  final Widget child;
  final ValueChanged<Size> onSizeChange;

  @override
  State<_SizeReportingWidget> createState() => _SizeReportingWidgetState();
}

class _SizeReportingWidgetState extends State<_SizeReportingWidget> {
  Size? _oldSize;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _notifySize());
    return widget.child;
  }

  void _notifySize() {
    if (!mounted) return;
    final size = context.size;
    if (size != null && size != _oldSize) {
      _oldSize = size;
      widget.onSizeChange(size);
    }
  }
}

class _CarouselStepperIndicator extends StatelessWidget {
  final int currentPage;

  const _CarouselStepperIndicator({required this.currentPage});

  static const _length = 3;

  @override
  Widget build(BuildContext context) {
    final active = DsfrColorDecisions.backgroundActionHighBlueFrance(context);
    final inactive = active.withValues(alpha: 0.4);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_length, (i) {
        final isActive = i == currentPage;
        return AnimatedContainer(
          duration: AnimationDurations.fast,
          width: isActive ? 24 : 10,
          height: 10,
          margin: const EdgeInsets.symmetric(horizontal: Margins.spacing_xs),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: isActive ? active : inactive,
          ),
        );
      }),
    );
  }
}

extension on PageController {
  Future<void> next() => nextPage(
    duration: AnimationDurations.medium,
    curve: Curves.fastEaseInToSlowEaseOut,
  );
}
