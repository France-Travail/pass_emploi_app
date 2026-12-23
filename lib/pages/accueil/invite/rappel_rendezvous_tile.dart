import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/network/post_evenement_engagement.dart';
import 'package:pass_emploi_app/pages/rendezvous/rendezvous_details_page.dart';
import 'package:pass_emploi_app/presentation/accueil/rappel_rendezvous_view_model.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/context_extensions.dart';

class RappelRendezvousTile extends StatelessWidget {
  const RappelRendezvousTile(this.rappel, {super.key});

  final RappelRendezvousViewModel rappel;

  @override
  Widget build(BuildContext context) {
    void openDetails() {
      context.trackEvenementEngagement(EvenementEngagement.RDV_DETAIL);
      RendezvousDetailsPage.show(context, rappel.source, rappel.id, isAvailable: rappel.isAvailable);
    }

    const radius = BorderRadius.all(Radius.circular(DsfrSpacings.s1v));
    final date = _DateDuRendezVous(rappel);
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
          rappel.title,
          style: DsfrTextStyle.bodyMdBold(
            color: DsfrColorDecisions.textTitleGrey(context),
          ),
        ),
        Text(
          rappel.subtitle,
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
      label: rappel.semanticsLabel,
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
  const _DateDuRendezVous(this.rappel);

  final RappelRendezvousViewModel rappel;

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
              Text(rappel.weekday, style: petit),
              Text(
                rappel.day,
                style: DsfrTextStyle.bodyXlBold(color: couleur).copyWith(height: 24 / 20),
              ),
              Text(rappel.month, style: petit),
            ],
          ),
        ),
      ),
    );
  }
}
