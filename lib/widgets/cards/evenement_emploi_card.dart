import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/pages/evenement_emploi/evenement_emploi_details_page.dart';
import 'package:pass_emploi_app/presentation/evenement_emploi/evenement_emploi_item_view_model.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_card_semantics.dart';
import 'package:pass_emploi_app/widgets/dsfr/dsfr_event_card.dart';

class EvenementEmploiCard extends StatelessWidget {
  final EvenementEmploiItemViewModel _viewModel;

  const EvenementEmploiCard(this._viewModel);

  @override
  Widget build(BuildContext context) {
    final modaliteLabel = _viewModel.modaliteLabel;
    final placesLabel = _viewModel.placesLabel;
    return DsfrEventCard(
      onTap: () => Navigator.of(context).push(
        EvenementEmploiDetailsPage.materialPageRoute(_viewModel.id),
      ),
      emoji: _viewModel.emoji,
      emojiBackgroundColor: _viewModel.emojiBackground,
      semanticsLabel: [
        _viewModel.type,
        ?modaliteLabel,
        _viewModel.titre,
        _viewModel.dateLabel,
        _viewModel.heureLabel,
        _viewModel.locationLabel,
        ?placesLabel,
        ..._viewModel.etiquettes,
      ].join('. '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: DsfrSpacings.s1w,
            runSpacing: DsfrSpacings.s1v,
            children: [
              DsfrStatusBadge(type: DsfrBadgeType.information, label: _viewModel.type),
              if (modaliteLabel != null) DsfrStatusBadge(type: DsfrBadgeType.news, label: modaliteLabel),
            ],
          ),
          const SizedBox(height: DsfrSpacings.s1w),
          Text(
            _viewModel.titre,
            style: DsfrTextStyle.bodyMdBold(
              color: DsfrColorDecisions.textTitleGrey(context),
            ),
          ),
          const SizedBox(height: DsfrSpacings.s1v),
          DsfrEventCardComplement(
            icon: DsfrIcons.businessCalendarEventLine,
            text: _viewModel.dateLabel,
          ),
          const SizedBox(height: DsfrSpacings.s1v),
          DsfrEventCardComplement(
            icon: DsfrIcons.systemTimeLine,
            text: _viewModel.heureLabel,
            semanticsLabel: _viewModel.heureLabel.toTimeAndDurationForScreenReaders(),
          ),
          if (_viewModel.locationLabel.trim().isNotEmpty) ...[
            const SizedBox(height: DsfrSpacings.s1v),
            DsfrEventCardComplement(
              icon: _viewModel.enLigneSeulement ? DsfrIcons.communicationVideoChatLine : DsfrIcons.mapMapPin2Line,
              text: _viewModel.locationLabel,
            ),
          ],
          if (placesLabel != null) ...[
            const SizedBox(height: DsfrSpacings.s1v),
            DsfrEventCardComplement(icon: DsfrIcons.userGroupLine, text: placesLabel),
          ],
          if (_viewModel.etiquettes.isNotEmpty) ...[
            const SizedBox(height: DsfrSpacings.s1w),
            EtiquettesEvenement(_viewModel.etiquettes),
          ],
        ],
      ),
    );
  }
}

/// Étiquettes « Jeunes » et « 1 jeune 1 solution », lues avec le reste de la carte ou de la fiche.
class EtiquettesEvenement extends StatelessWidget {
  const EtiquettesEvenement(this.etiquettes, {super.key});

  final List<String> etiquettes;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Wrap(
        spacing: DsfrSpacings.s1w,
        runSpacing: DsfrSpacings.s1v,
        children: [
          for (final etiquette in etiquettes)
            DsfrTag(
              label: etiquette,
              size: DsfrComponentSize.sm,
              backgroundColor: DsfrColorDecisions.backgroundActionLowBlueFrance(context),
              textColor: DsfrColorDecisions.textActionHighBlueFrance(context),
            ),
        ],
      ),
    );
  }
}
