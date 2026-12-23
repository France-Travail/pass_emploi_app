import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:intl/intl.dart';
import 'package:pass_emploi_app/features/accueil/accueil_rappel.dart';
import 'package:pass_emploi_app/network/post_evenement_engagement.dart';
import 'package:pass_emploi_app/pages/rendezvous/rendezvous_details_page.dart';
import 'package:pass_emploi_app/presentation/accueil/invite_accueil_view_model.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_state_source.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/context_extensions.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

class RappelRendezvousTile extends StatelessWidget {
  const RappelRendezvousTile(this.rappel, {super.key});

  final RappelRendezvous rappel;

  @override
  Widget build(BuildContext context) {
    final rdv = rappel.rendezvous;
    final title = rdv.title?.trim().isNotEmpty == true ? rdv.title!.trim() : rdv.type.label;
    final hour = rdv.date.toHourWithHSeparator();
    final place = [
      rdv.organism,
      rdv.modality,
      rdv.address,
    ].whereType<String>().map((s) => s.trim()).where((s) => s.isNotEmpty).firstOrNull;
    final label = [
      Strings.accueilRendezvousSection,
      title,
      rdv.date.toDayOfWeekWithFullMonth(),
      hour.toTimeAndDurationForScreenReaders(),
      ?place,
    ].join('. ');
    void openDetails() {
      context.trackEvenementEngagement(EvenementEngagement.RDV_DETAIL);
      RendezvousDetailsPage.show(
        context,
        rappel.isSession ? RendezvousStateSource.sessionMiloDetails : RendezvousStateSource.accueilProchainRendezvous,
        rdv.id,
        isAvailable: rappel.isSession ? canShowRappel : (state) => rappelRendezvous(state) == rappel,
      );
    }

    const radius = BorderRadius.all(Radius.circular(DsfrSpacings.s1v));
    final date = _DateDuRendezVous(rdv.date);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: DsfrSpacings.s0v5,
      children: [
        Text(
          Strings.accueilRendezvousSection,
          style: DsfrTextStyle.bodySm(
            color: DsfrColorDecisions.textMentionGrey(context),
          ),
        ),
        Text(
          title,
          style: DsfrTextStyle.bodyMdBold(
            color: DsfrColorDecisions.textTitleGrey(context),
          ),
        ),
        Text(
          [hour, ?place].join(' · '),
          style: DsfrTextStyle.bodySm(
            color: DsfrColorDecisions.textDefaultGrey(context),
          ),
        ),
      ],
    );
    final arrow = Icon(
      DsfrIcons.systemArrowRightSLine,
      size: DsfrSpacings.s3w,
      color: DsfrColorDecisions.textActionHighBlueFrance(context),
    );
    return Semantics(
      button: true,
      label: label,
      onTap: openDetails,
      excludeSemantics: true,
      child: Material(
        color: DsfrColorDecisions.backgroundDefaultGrey(context),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: DsfrColorDecisions.borderActionHighBlueFrance(context),
          ),
        ),
        child: InkWell(
          onTap: openDetails,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              DsfrSpacings.s3v,
              DsfrSpacings.s3v,
              DsfrSpacings.s2w,
              DsfrSpacings.s3v,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final titleFontSize = MediaQuery.textScalerOf(context).scale(16);
                if (constraints.maxWidth < 15 * titleFontSize) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsfrSpacings.s1w,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [date, arrow],
                      ),
                      text,
                    ],
                  );
                }
                return Row(
                  spacing: DsfrSpacings.s3v,
                  children: [
                    date,
                    Expanded(child: text),
                    arrow,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _DateDuRendezVous extends StatelessWidget {
  const _DateDuRendezVous(this.date);

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final couleur = DsfrColorDecisions.textTitleGrey(context);
    final petit = DsfrTextStyle.bodyXs(color: couleur).copyWith(height: 16 / 12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DsfrColorDecisions.backgroundContrastBlueFrance(context),
        borderRadius: BorderRadius.circular(DsfrSpacings.s1v5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 52, minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.all(DsfrSpacings.s1v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(DateFormat('E', locale).format(date), style: petit),
              Text(
                '${date.day}',
                style: DsfrTextStyle.bodyXlBold(color: couleur).copyWith(height: 24 / 20),
              ),
              Text(date.toAbbreviatedMonth(), style: petit),
            ],
          ),
        ),
      ),
    );
  }
}
