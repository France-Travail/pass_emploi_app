import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/features/events/list/event_list_actions.dart';
import 'package:pass_emploi_app/presentation/auto_inscription_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/widgets/confetti_wrapper.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';
import 'package:pass_emploi_app/widgets/retry.dart';
import 'package:pass_emploi_app/widgets/success/bottom_actions.dart';
import 'package:pass_emploi_app/widgets/success/success_illustration.dart';

class AutoInscriptionPage extends StatelessWidget {
  final String sessionId;

  const AutoInscriptionPage(this.sessionId, {super.key});

  static MaterialPageRoute<bool?> route(String sessionId) {
    return MaterialPageRoute<bool?>(
      fullscreenDialog: true,
      builder: (_) => AutoInscriptionPage(sessionId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConfettiWrapper(
      builder: (context, confettiController) {
        return StoreConnector<AppState, AutoInscriptionViewModel>(
          converter: (store) => AutoInscriptionViewModel.create(store, sessionId),
          builder: (context, vm) => _Builder(vm),
          onInitialBuild: (vm) => _onResult(context, null, vm, confettiController),
          onDidChange: (previous, vm) => _onResult(context, previous, vm, confettiController),
          onDispose: (store) => store.dispatch(EventListRequestAction(DateTime.now(), forceRefresh: true)),
          distinct: true,
        );
      },
    );
  }

  void _onResult(
    BuildContext context,
    AutoInscriptionViewModel? oldVm,
    AutoInscriptionViewModel newVm,
    ConfettiController confettiController,
  ) {
    if (!context.mounted || ModalRoute.isCurrentOf(context) != true) return;
    if (newVm.displayState == DisplayState.CONTENT && oldVm?.displayState != DisplayState.CONTENT) {
      confettiController.play();
    }
    if (newVm.estConflitHoraire) {
      Navigator.of(context).pop(false);
    }
  }
}

class _Builder extends StatelessWidget {
  const _Builder(this.vm);
  final AutoInscriptionViewModel vm;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = DsfrColorDecisions.backgroundDefaultGrey(context);
    return Theme(
      data: isDarkMode ? PassEmploiTheme.darkData : PassEmploiTheme.data,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: SecondaryAppBar(
          title: Strings.demandeInscriptionConfirmationTitle,
          backgroundColor: backgroundColor,
        ),
        body: switch (vm.displayState) {
          DisplayState.CONTENT => _Content(vm),
          DisplayState.FAILURE => _Failure(vm),
          _ => _Loading(),
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  final AutoInscriptionViewModel vm;

  const _Content(this.vm);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsfrSpacings.s2w),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: DsfrSpacings.s3w),
                    const SuccessIllustration(size: 160),
                    const SizedBox(height: DsfrSpacings.s3w),
                    Semantics(
                      headingLevel: 2,
                      child: Text(
                        vm.eventTitle,
                        textAlign: TextAlign.center,
                        style: DsfrTextStyle.headline4(color: DsfrColorDecisions.textTitleGrey(context)),
                      ),
                    ),
                    const SizedBox(height: DsfrSpacings.s1w),
                    Text(
                      Strings.autoInscriptionContent,
                      textAlign: TextAlign.center,
                      style: DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textDefaultGrey(context)),
                    ),
                  ],
                ),
              ),
            ),
            BottomActions(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: DsfrButton(
                    label: Strings.consulterAutresEvennements,
                    variant: DsfrButtonVariant.primary,
                    size: DsfrComponentSize.md,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

class _Failure extends StatelessWidget {
  _Failure(this.vm);
  final AutoInscriptionViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Retry(
      vm.errorMessage ?? "",
      () => Navigator.of(context).pop(),
      buttonLabel: Strings.demandeInscriptionErrorButton,
    );
  }
}
