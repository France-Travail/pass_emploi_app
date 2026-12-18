import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/features/login/login_actions.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/ui/theme.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:redux/redux.dart';

// Parcours obligatoire : revenir en arrière déconnecte, on demande donc confirmation avant.
Future<void> confirmQuestionnaireLogout(BuildContext context, Store<AppState> store) async {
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
        child: const _LogoutConfirmation(),
      ),
    ),
  );
  if (confirmed == true) store.dispatch(RequestLogoutAction(LogoutReason.userLogout));
}

class _LogoutConfirmation extends StatelessWidget {
  const _LogoutConfirmation();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A11y : le titre est un en-tête et reçoit le focus du lecteur d'écran à l'ouverture.
        AutoFocusA11y(
          child: Semantics(
            headingLevel: 1,
            child: Text(
              Strings.onboardingQuestionnaireLogoutTitle,
              style: DsfrTextStyle.headline4(
                color: DsfrColorDecisions.textTitleGrey(context),
              ),
            ),
          ),
        ),
        const SizedBox(height: DsfrSpacings.s2w),
        Text(
          Strings.onboardingQuestionnaireLogoutContent,
          style: DsfrTextStyle.bodyMd(
            color: DsfrColorDecisions.textDefaultGrey(context),
          ),
        ),
        const SizedBox(height: DsfrSpacings.s4w),
        DsfrButton(
          label: Strings.onboardingQuestionnaireLogoutConfirm,
          variant: DsfrButtonVariant.primary,
          size: DsfrComponentSize.lg,
          onPressed: () => Navigator.pop(context, true),
        ),
        const SizedBox(height: DsfrSpacings.s2w),
        DsfrButton(
          label: Strings.onboardingQuestionnaireLogoutCancel,
          variant: DsfrButtonVariant.secondary,
          size: DsfrComponentSize.lg,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}
