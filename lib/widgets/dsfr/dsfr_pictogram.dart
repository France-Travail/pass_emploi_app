import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Pictogramme DSFR décoratif (SVG à 3 calques : majeur, mineur, décoratif).
///
/// Les SVG DSFR sont dessinés avec les couleurs du thème clair. En thème sombre, chaque calque reprend le token
/// « artwork » correspondant, comme le demande le DSFR (« changer directement les tokens »).
class DsfrPictogram extends StatelessWidget {
  const DsfrPictogram({super.key, required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorMapper: _DsfrArtworkColorMapper(
        major: DsfrColorDecisions.artworkMajorBlueFrance(context),
        minor: DsfrColorDecisions.artworkMinorRedMarianne(context),
        decorative: DsfrColorDecisions.artworkDecorativeBlueFrance(context),
      ),
    );
  }
}

class _DsfrArtworkColorMapper extends ColorMapper {
  const _DsfrArtworkColorMapper({required this.major, required this.minor, required this.decorative});

  static const _lightMajor = Color(0xFF000091);
  static const _lightMinor = Color(0xFFE1000F);
  static const _lightDecorative = Color(0xFFECECFE);

  final Color major;
  final Color minor;
  final Color decorative;

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) {
    if (color == _lightMajor) return major;
    if (color == _lightMinor) return minor;
    if (color == _lightDecorative) return decorative;
    return color;
  }

  // Le mapper fait partie de la clé du cache SVG : l'égalité par valeur évite de reparser le SVG à chaque build.
  @override
  bool operator ==(Object other) =>
      other is _DsfrArtworkColorMapper && other.major == major && other.minor == minor && other.decorative == decorative;

  @override
  int get hashCode => Object.hash(major, minor, decorative);
}
