import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/widgets/a11y/external_link_semantics.dart';

class DsfrProfilCard extends StatelessWidget {
  const DsfrProfilCard({
    super.key,
    required this.leading,
    required this.title,
    this.description,
    this.descriptionMaxLines,
    this.onTap,
    this.showChevron,
    this.semanticsLink = false,
    this.semanticsLinkDestination = LinkDestination.website,
    this.semanticsLinkUrl,
    this.semanticsLabel,
  });

  final Widget leading;
  final String title;
  final String? description;
  final int? descriptionMaxLines;
  final VoidCallback? onTap;
  final bool? showChevron;
  final bool semanticsLink;
  final LinkDestination semanticsLinkDestination;

  /// Adresse du lien : donne le rôle lien sur Android (voir [ExternalLinkSemantics]).
  final String? semanticsLinkUrl;
  final String? semanticsLabel;

  bool get _showChevron => showChevron ?? onTap != null;

  bool get _isTappable => onTap != null;

  bool get _isLink => _isTappable && semanticsLink;

  String get _resolvedSemanticsLabel {
    if (semanticsLabel != null) return semanticsLabel!;
    return [
      title,
      if (description != null && description!.isNotEmpty) description!,
    ].join('. ');
  }

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(4));
    final shape = RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: DsfrColorDecisions.borderDefaultGrey(context)),
    );

    // A11y 2.3 : contour de focus DSFR autour de la tuile (hors de la découpe arrondie), à la place du voile gris.
    // Le Focus englobant ne prend pas le focus lui-même : il signale celui de l'InkWell.
    final card = ExcludeSemantics(
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        child: Builder(
          builder: (context) => DsfrFocusWidget(
            isFocused: Focus.of(context).hasFocus,
            borderRadius: radius,
            child: Material(
              color: DsfrColorDecisions.backgroundDefaultGrey(context),
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                customBorder: shape,
                focusColor: DsfrColorDecisions.backgroundTransparent(context),
                child: Padding(
                  padding: const EdgeInsets.all(DsfrSpacings.s3v),
                  child: Row(
                    children: [
                      leading,
                      const SizedBox(width: DsfrSpacings.s3v),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: DsfrTextStyle.bodyMdBold(color: DsfrColorDecisions.textTitleBlueFrance(context)),
                            ),
                            if (description != null)
                              Text(
                                description!,
                                maxLines: descriptionMaxLines,
                                overflow: descriptionMaxLines != null ? TextOverflow.ellipsis : null,
                                style: DsfrTextStyle.bodyXs(color: DsfrColorDecisions.textTitleGrey(context)),
                              ),
                          ],
                        ),
                      ),
                      if (_showChevron)
                        Icon(
                          DsfrIcons.systemArrowRightSLine,
                          size: 16,
                          color: DsfrColorDecisions.textTitleBlueFrance(context),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // A11y 5.1 : un lien est exposé via ExternalLinkSemantics (rôle lien, y compris sur Android).
    if (_isLink) {
      return ExternalLinkSemantics(
        label: _resolvedSemanticsLabel,
        onTap: onTap,
        destination: semanticsLinkDestination,
        url: semanticsLinkUrl,
        excludeSemantics: false,
        child: card,
      );
    }

    return Semantics(
      container: true,
      button: _isTappable,
      label: _resolvedSemanticsLabel,
      onTap: onTap,
      child: card,
    );
  }
}

class DsfrProfilCardIcon extends StatelessWidget {
  const DsfrProfilCardIcon({
    super.key,
    required this.icon,
    required this.backgroundColor,
  });

  final IconData icon;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.all(Radius.circular(15)),
      ),
      child: SizedBox.square(
        dimension: 48,
        child: Icon(
          icon,
          size: 24,
          color: DsfrColorDecisions.textTitleBlueFrance(context),
        ),
      ),
    );
  }
}

class DsfrProfilCardImage extends StatelessWidget {
  const DsfrProfilCardImage({
    super.key,
    required this.imageAsset,
    this.backgroundColor,
    this.fit = BoxFit.cover,
  });

  final String imageAsset;
  final Color? backgroundColor;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor ?? DsfrColorDecisions.backgroundContrastGrey(context),
        borderRadius: const BorderRadius.all(Radius.circular(15)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(15)),
        child: SizedBox.square(
          dimension: 48,
          child: Image.asset(imageAsset, fit: fit),
        ),
      ),
    );
  }
}
