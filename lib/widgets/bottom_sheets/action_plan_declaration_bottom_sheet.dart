import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pass_emploi_app/analytics/analytics_constants.dart';
import 'package:pass_emploi_app/features/action_plan/action_plan_actions.dart';
import 'package:pass_emploi_app/pages/user_action/create/create_user_action_form_step2.dart';
import 'package:pass_emploi_app/presentation/action_plan/action_plan_declaration_view_model.dart';
import 'package:pass_emploi_app/presentation/display_state.dart';
import 'package:pass_emploi_app/presentation/model/date_input_source.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/drawables.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/accessibility_utils.dart';
import 'package:pass_emploi_app/widgets/a11y/auto_focus.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';
import 'package:pass_emploi_app/widgets/date_pickers/past_date_choice.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_bottom_sheet.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_card_semantics.dart';

class ActionPlanDeclarationBottomSheet extends StatefulWidget {
  const ActionPlanDeclarationBottomSheet({
    super.key,
    required this.actionId,
    this.aujourdhuiPreselectionne = false,
    this.libelleRetour,
  });

  final String actionId;

  /// « Aujourd'hui » est déjà choisi à l'ouverture (le jeune vient de répondre « Oui, c'est fait »).
  final bool aujourdhuiPreselectionne;

  /// Libellé du bouton de retour après l'enregistrement ; par défaut « Retour à mon plan d'action ».
  final String? libelleRetour;

  static Future<void> show(
    BuildContext context,
    String actionId, {
    bool aujourdhuiPreselectionne = false,
    String? libelleRetour,
  }) {
    StoreProvider.of<AppState>(context).dispatch(ActionPlanDeclarationResetAction());
    return showDsfrBottomSheet<void>(
      context: context,
      name: AnalyticsScreenNames.actionPlanDeclaration,
      builder: (context) => ActionPlanDeclarationBottomSheet(
        actionId: actionId,
        aujourdhuiPreselectionne: aujourdhuiPreselectionne,
        libelleRetour: libelleRetour,
      ),
    );
  }

  @override
  State<ActionPlanDeclarationBottomSheet> createState() => _ActionPlanDeclarationBottomSheetState();
}

class _ActionPlanDeclarationBottomSheetState extends State<ActionPlanDeclarationBottomSheet> {
  DateInputSource _date = DateNotInitialized();
  final TextEditingController _commentaire = TextEditingController();

  @override
  void dispose() {
    _commentaire.dispose();
    super.dispose();
  }

  bool _peutDeclarer(ActionPlanDeclarationViewModel viewModel) {
    if (viewModel.displayState == DisplayState.LOADING) return false;
    if (!_date.isValid) return false;
    return !viewModel.commentaireRequis || _commentaire.text.trim().isNotEmpty;
  }

  void _annoncer(ActionPlanDeclarationViewModel? ancien, ActionPlanDeclarationViewModel nouveau) {
    if (ancien?.displayState == nouveau.displayState) return;
    if (nouveau.displayState == DisplayState.FAILURE && nouveau.messageErreur != null) {
      A11yUtils.announce(nouveau.messageErreur!);
    } else if (nouveau.displayState == DisplayState.CONTENT) {
      // A11y 1.1 : l'emoji « 🎉 » du titre n'est pas annoncé (« cornet à confetti »).
      A11yUtils.announce(
        '${Strings.userActionConfirmationTitle(nouveau.prenom).removeEmojisForScreenReaders()} '
        '${Strings.actionPlanDeclarationSuccesEnregistree}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StoreConnector<AppState, ActionPlanDeclarationViewModel>(
      converter: (store) => ActionPlanDeclarationViewModel.create(store, widget.actionId),
      distinct: true,
      onDidChange: _annoncer,
      builder: (context, viewModel) {
        final enChargement = viewModel.displayState == DisplayState.LOADING;
        final succes = viewModel.displayState == DisplayState.CONTENT;
        return PopScope(
          canPop: !enChargement,
          child: DsfrBottomSheet(
            isDismissible: !enChargement,
            actions: succes ? null : _actions(viewModel),
            child: succes ? _Succes(viewModel: viewModel, libelleRetour: widget.libelleRetour) : _formulaire(viewModel),
          ),
        );
      },
    );
  }

  Widget _formulaire(ActionPlanDeclarationViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.categorie != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: DsfrCategoryTag.emploiCategory(label: viewModel.categorie!),
          ),
          const SizedBox(height: DsfrSpacings.s1w),
        ],
        // A11y 7.1 / 10.2 : titre de la feuille, en-tête, qui reçoit le focus à l'ouverture.
        AutoFocusA11y(
          child: Semantics(
            headingLevel: 1,
            child: Text(
              viewModel.titre,
              style: DsfrTextStyle.headline5(color: DsfrColorDecisions.textTitleGrey(context)),
            ),
          ),
        ),
        const SizedBox(height: DsfrSpacings.s3w),
        PastDateChoice(
          title: Strings.actionPlanDeclarationQuand,
          preselectToday: widget.aujourdhuiPreselectionne,
          onDateChanged: (date) => setState(() => _date = date),
        ),
        if (viewModel.commentaireRequis) ...[
          const SizedBox(height: DsfrSpacings.s3w),
          UserActionDescriptionField(
            descriptionController: _commentaire,
            onDescriptionChanged: (_) => setState(() {}),
            onClear: () => setState(_commentaire.clear),
            hintText: Strings.actionPlanDeclarationDecrireExemple,
            // A11y 9.7 : la description n'est demandée (et obligatoire) qu'à un jeune Mission Locale.
            label: Strings.actionPlanDeclarationDecrireObligatoire,
            helpText: Strings.actionPlanDeclarationDecrireAide,
            isInvalid: false,
          ),
        ],
      ],
    );
  }

  Widget _actions(ActionPlanDeclarationViewModel viewModel) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.messageErreur != null) ...[
          DsfrAlert(
            type: DsfrAlertType.error,
            description: DsfrAlertDescriptionText(viewModel.messageErreur!),
          ),
          const SizedBox(height: DsfrSpacings.s2w),
        ],
        if (viewModel.displayState == DisplayState.LOADING) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: DsfrSpacings.s2w),
        ],
        DsfrButton(
          label: Strings.markActionAsDone,
          icon: DsfrIcons.systemCheckLine,
          variant: DsfrButtonVariant.primary,
          size: DsfrComponentSize.lg,
          onPressed: _peutDeclarer(viewModel) ? () => viewModel.onDeclare(_date.selectedDate, _commentaire.text) : null,
        ),
      ],
    );
  }
}

class _Succes extends StatelessWidget {
  const _Succes({required this.viewModel, this.libelleRetour});

  final ActionPlanDeclarationViewModel viewModel;
  final String? libelleRetour;

  @override
  Widget build(BuildContext context) {
    final texte = DsfrTextStyle.bodyMd(color: DsfrColorDecisions.textTitleGrey(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: SvgPicture.asset(Drawables.illustrationSuccess, width: 56, height: 56, excludeFromSemantics: true),
        ),
        const SizedBox(height: DsfrSpacings.s3v),
        Center(child: DsfrCategoryTag.actionDone()),
        const SizedBox(height: DsfrSpacings.s3v),
        // A11y 7.1 : « Bravo, Léa ! » est le titre de la confirmation.
        Semantics(
          headingLevel: 1,
          child: Text(
            Strings.userActionConfirmationTitle(viewModel.prenom),
            // A11y 1.1 : l'emoji « 🎉 » est décoratif.
            semanticsLabel: Strings.userActionConfirmationTitle(viewModel.prenom).removeEmojisForScreenReaders(),
            textAlign: TextAlign.center,
            style: DsfrTextStyle.headline3(color: DsfrColorDecisions.textTitleGrey(context)),
          ),
        ),
        const SizedBox(height: DsfrSpacings.s1w),
        Text(Strings.actionPlanDeclarationSuccesEnregistree, textAlign: TextAlign.center, style: texte),
        const SizedBox(height: DsfrSpacings.s2w),
        Text(Strings.actionPlanDeclarationSuccesConseiller, textAlign: TextAlign.center, style: texte),
        const SizedBox(height: DsfrSpacings.s4w),
        DsfrButton(
          label: Strings.actionPlanDeclarationVoirAgenda,
          variant: DsfrButtonVariant.primary,
          size: DsfrComponentSize.lg,
          onPressed: () {
            Navigator.of(context).pop();
            viewModel.onVoirAgenda();
          },
        ),
        const SizedBox(height: DsfrSpacings.s2w),
        DsfrButton(
          label: libelleRetour ?? Strings.actionPlanDeclarationRetourPlan,
          variant: DsfrButtonVariant.secondary,
          size: DsfrComponentSize.lg,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
