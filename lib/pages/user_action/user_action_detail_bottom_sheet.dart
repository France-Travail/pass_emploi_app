import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/pages/user_action/duplicate/duplicate_user_action_page.dart';
import 'package:pass_emploi_app/pages/user_action/update/update_user_action_page.dart';
import 'package:pass_emploi_app/presentation/user_action/user_action_bottom_sheet_view_model.dart';
import 'package:pass_emploi_app/presentation/user_action/user_action_state_source.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/app_icons.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_bottom_sheet.dart';

class UserActionDetailsBottomSheet extends StatelessWidget {
  const UserActionDetailsBottomSheet({
    required this.source,
    required this.actionId,
  });
  final UserActionStateSource source;
  final String actionId;

  static Future<void> show(
    BuildContext context,
    UserActionStateSource source,
    String actionId,
  ) {
    return showDsfrBottomSheet(
      context: context,
      name: AnalyticsScreenNames.userActionUpdate,
      builder: (context) => UserActionDetailsBottomSheet(source: source, actionId: actionId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, UserActionBottomSheetViewModel>(
      converter: (store) => UserActionBottomSheetViewModel.create(store, source, actionId),
      builder: (context, viewModel) {
        return DsfrBottomSheet(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AutoFocusA11y(
                child: Semantics(
                  headingLevel: 1,
                  child: Text(
                    Strings.userActionBottomSheetTitle,
                    style: DsfrTextStyle.headline5(
                      color: DsfrColorDecisions.textTitleGrey(context),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: DsfrSpacings.s4w),
              DsfrButton(
                label: Strings.duplicate,
                icon: AppIcons.content_copy_rounded,
                variant: DsfrButtonVariant.primary,
                size: DsfrComponentSize.md,
                onPressed: () {
                  final navigator = Navigator.of(context);
                  navigator.pop();
                  navigator.push(
                    DuplicateUserActionPage.route(
                      viewModel.source,
                      viewModel.userActionId,
                    ),
                  );
                },
              ),
              if (viewModel.withUpdateButton) ...[
                const SizedBox(height: DsfrSpacings.s2w),
                DsfrButton(
                  label: Strings.userActionBottomSheetEdit,
                  icon: DsfrIcons.designEditLine,
                  variant: DsfrButtonVariant.primary,
                  size: DsfrComponentSize.md,
                  onPressed: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.push(
                      UpdateUserActionPage.route(
                        viewModel.source,
                        viewModel.userActionId,
                      ),
                    );
                  },
                ),
              ],
              if (viewModel.withDeleteButton) ...[
                const SizedBox(height: DsfrSpacings.s2w),
                DsfrButton(
                  label: Strings.userActionBottomSheetDelete,
                  icon: DsfrIcons.systemDeleteBinLine,
                  variant: DsfrButtonVariant.secondary,
                  size: DsfrComponentSize.md,
                  foregroundColor: DsfrColorDecisions.textDefaultError(context),
                  onPressed: () {
                    viewModel.onDelete();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
